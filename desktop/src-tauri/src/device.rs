//! Talks to an iPhone over USB (or Wi-Fi via usbmuxd) using the idevice crate,
//! the same engine the Loci iPhone app uses.
//!
//! Everything here needs Apple's usbmuxd: on Windows that comes with iTunes or
//! the Apple Devices app, on macOS it is built in.

use std::{collections::HashMap, path::PathBuf, sync::Arc, time::Duration};

use idevice::{
    IdeviceService, RemoteXpcClient, RsdService,
    amfi::AmfiClient,
    core_device_proxy::CoreDeviceProxy,
    dvt::{location_simulation::LocationSimulationClient, remote_server::RemoteServerClient},
    lockdown::LockdownClient,
    mobile_image_mounter::ImageMounter,
    provider::{IdeviceProvider, UsbmuxdProvider},
    remote_pairing::{RemotePairingClient, RpPairingFile},
    rsd::RsdHandshake,
    services::simulate_location::LocationSimulationService,
    usbmuxd::{Connection, UsbmuxdAddr, UsbmuxdConnection},
};
use serde::Serialize;
use tokio::sync::{Mutex, watch};

const LABEL: &str = "loci-desktop";
const DDI_BASE: &str =
    "https://raw.githubusercontent.com/doronz88/DeveloperDiskImage/main/PersonalizedImages/Xcode_iOS_DDI_Personalized";

#[derive(Debug, Clone, Serialize)]
pub struct Device {
    pub udid: String,
    pub name: String,
    pub usb: bool,
}

/// What the setup guide shows for a connected phone.
#[derive(Debug, Clone, Serialize, Default)]
pub struct Status {
    pub udid: String,
    pub name: String,
    pub ios: String,
    /// The computer is trusted (a pairing record exists and works).
    pub paired: bool,
    /// Settings > Privacy & Security > Developer Mode is on.
    pub developer_mode: bool,
    /// The developer disk image is mounted (needed for location).
    pub image_mounted: bool,
}

/// A running location session per phone. Dropping the sender stops it.
type Sessions = Arc<Mutex<HashMap<String, watch::Sender<Option<(f64, f64)>>>>>;

#[derive(Default, Clone)]
pub struct Engine {
    sessions: Sessions,
}

fn err(e: impl std::fmt::Debug) -> String {
    format!("{e:?}")
}

async fn usbmuxd() -> Result<UsbmuxdConnection, String> {
    UsbmuxdConnection::default().await.map_err(|_| {
        "Can't reach Apple's phone service. On Windows, install iTunes or Apple Devices from apple.com, then plug the iPhone in again.".to_string()
    })
}

async fn provider(udid: &str) -> Result<UsbmuxdProvider, String> {
    let mut mux = usbmuxd().await?;
    let dev = mux
        .get_device(udid)
        .await
        .map_err(|_| "The iPhone isn't connected any more. Plug it in and unlock it.".to_string())?;
    Ok(dev.to_provider(UsbmuxdAddr::default(), LABEL))
}

async fn lockdown_session(p: &UsbmuxdProvider) -> Result<LockdownClient, String> {
    let mut lockdown = LockdownClient::connect(p).await.map_err(err)?;
    let pairing = p.get_pairing_file().await.map_err(|_| "not paired".to_string())?;
    lockdown.start_session(&pairing).await.map_err(|_| "not paired".to_string())?;
    Ok(lockdown)
}

fn major(ios: &str) -> u32 {
    ios.split('.').next().and_then(|m| m.parse().ok()).unwrap_or(0)
}

impl Engine {
    /// Phones usbmuxd can see, USB first.
    pub async fn devices(&self) -> Result<Vec<Device>, String> {
        let mut mux = usbmuxd().await?;
        let devs = mux.get_devices().await.map_err(err)?;
        let mut out = Vec::new();
        for d in devs {
            let usb = d.connection_type == Connection::Usb;
            if out.iter().any(|x: &Device| x.udid == d.udid) {
                continue;
            }
            let p = d.to_provider(UsbmuxdAddr::default(), LABEL);
            let name = match LockdownClient::connect(&p).await {
                Ok(mut l) => l
                    .get_value(Some("DeviceName"), None)
                    .await
                    .ok()
                    .and_then(|v| v.as_string().map(str::to_string))
                    .unwrap_or_else(|| "iPhone".into()),
                Err(_) => "iPhone".into(),
            };
            out.push(Device { udid: d.udid.clone(), name, usb });
        }
        out.sort_by_key(|d| !d.usb);
        Ok(out)
    }

    pub async fn status(&self, udid: &str) -> Result<Status, String> {
        let p = provider(udid).await?;
        let mut s = Status { udid: udid.into(), ..Default::default() };
        let mut lockdown = LockdownClient::connect(&p).await.map_err(err)?;
        s.name = lockdown
            .get_value(Some("DeviceName"), None)
            .await
            .ok()
            .and_then(|v| v.as_string().map(str::to_string))
            .unwrap_or_else(|| "iPhone".into());
        s.ios = lockdown
            .get_value(Some("ProductVersion"), None)
            .await
            .ok()
            .and_then(|v| v.as_string().map(str::to_string))
            .unwrap_or_default();

        let Ok(mut lockdown) = lockdown_session(&p).await else {
            return Ok(s);
        };
        s.paired = true;
        // Older iPhones (before iOS 16) have no Developer Mode switch.
        s.developer_mode = if major(&s.ios) < 16 {
            true
        } else {
            lockdown
                .get_value(Some("DeveloperModeStatus"), Some("com.apple.security.mac.amfi"))
                .await
                .ok()
                .and_then(|v| v.as_boolean())
                .unwrap_or(false)
        };
        if s.developer_mode
            && let Ok(mut mounter) = ImageMounter::connect(&p).await
        {
            let kind = if major(&s.ios) < 17 { "Developer" } else { "Personalized" };
            s.image_mounted = mounter.lookup_image(kind).await.map(|sig| !sig.is_empty()).unwrap_or(false);
        }
        Ok(s)
    }

    /// Asks the phone to trust this computer. The person taps Trust and enters
    /// their passcode on the phone; we wait up to about a minute.
    pub async fn pair(&self, udid: &str) -> Result<(), String> {
        let mut mux = usbmuxd().await?;
        let dev = mux.get_device(udid).await.map_err(err)?;
        let p = dev.to_provider(UsbmuxdAddr::default(), LABEL);
        let buid = mux.get_buid().await.map_err(err)?;
        let host_id = uuid::Uuid::new_v4().to_string().to_uppercase();
        let mut last = String::new();
        for _ in 0..30 {
            let mut lockdown = LockdownClient::connect(&p).await.map_err(err)?;
            match lockdown.pair(host_id.clone(), buid.clone(), Some("Loci Desktop")).await {
                Ok(mut pairing) => {
                    pairing.udid = Some(udid.to_string());
                    let bytes = pairing.serialize().map_err(err)?;
                    mux.save_pair_record(udid, bytes).await.map_err(err)?;
                    return Ok(());
                }
                Err(e) => {
                    last = err(e);
                    tokio::time::sleep(Duration::from_secs(2)).await;
                }
            }
        }
        Err(format!("The iPhone didn't trust this computer. Unlock it, tap Trust, enter your passcode, then try again. ({last})"))
    }

    /// Makes the Developer Mode switch appear in the phone's Settings.
    pub async fn reveal_developer_mode(&self, udid: &str) -> Result<(), String> {
        let p = provider(udid).await?;
        let mut amfi = AmfiClient::connect(&p).await.map_err(err)?;
        amfi.reveal_developer_mode_option_in_ui().await.map_err(err)
    }

    /// Downloads (once) and mounts the developer disk image.
    pub async fn mount_image(&self, udid: &str, cache: PathBuf) -> Result<(), String> {
        let p = provider(udid).await?;
        let mut lockdown = lockdown_session(&p).await?;
        let ios = lockdown
            .get_value(Some("ProductVersion"), None)
            .await
            .ok()
            .and_then(|v| v.as_string().map(str::to_string))
            .unwrap_or_default();
        if major(&ios) < 17 {
            return Err("This iPhone is older than iOS 17. Open Xcode once with it plugged in to set it up.".into());
        }
        let chip = lockdown
            .get_value(Some("UniqueChipID"), None)
            .await
            .map_err(err)?
            .as_unsigned_integer()
            .ok_or("No chip ID")?;

        // Already loaded (for example by Xcode): nothing to do.
        if let Ok(mut m) = ImageMounter::connect(&p).await
            && m.lookup_image("Personalized").await.map(|s| !s.is_empty()).unwrap_or(false)
        {
            return Ok(());
        }

        tokio::fs::create_dir_all(&cache).await.map_err(err)?;
        let mut files = Vec::new();
        for name in ["Image.dmg", "Image.dmg.trustcache", "BuildManifest.plist"] {
            let path = cache.join(name);
            if !path.exists() {
                let bytes = reqwest::get(format!("{DDI_BASE}/{name}"))
                    .await
                    .and_then(|r| r.error_for_status())
                    .map_err(|e| format!("Couldn't download the developer image: {e}"))?
                    .bytes()
                    .await
                    .map_err(err)?;
                tokio::fs::write(&path, &bytes).await.map_err(err)?;
            }
            files.push(tokio::fs::read(&path).await.map_err(err)?);
        }
        let manifest = files.pop().unwrap();
        let trust_cache = files.pop().unwrap();
        let image = files.pop().unwrap();

        let mut mounter = ImageMounter::connect(&p).await.map_err(err)?;
        mounter
            .mount_personalized(&p, image, trust_cache, &manifest, None, chip)
            .await
            .map_err(|e| {
                let raw = format!("{e:?}");
                if raw.contains("ImageMountFailed") {
                    format!(
                        "The iPhone refused the developer image. Unlock it, stay on the Home Screen and click Set up again. \
                         If it still fails (common on iOS betas), plug it into a Mac and open Xcode once; \
                         that loads the image until the phone restarts. ({raw})"
                    )
                } else {
                    format!("Couldn't mount the developer image: {raw}")
                }
            })
    }

    /// Creates an RPPairing file (the kind Loci's Whole iPhone mode imports)
    /// over USB. The person may need to tap Trust on the iPhone.
    pub async fn export_pairing(&self, udid: &str, path: PathBuf) -> Result<(), String> {
        let p = provider(udid).await?;
        let proxy = CoreDeviceProxy::connect(&p)
            .await
            .map_err(|_| "This needs iOS 17 or newer, connected with a cable.".to_string())?;
        let rsd_port = proxy.tunnel_info().server_rsd_port;
        let adapter = proxy.create_software_tunnel().map_err(err)?;
        let mut adapter = adapter.to_async_handle();
        let stream = adapter.connect(rsd_port).await.map_err(err)?;
        let handshake = RsdHandshake::new(stream).await.map_err(err)?;
        let ts = handshake
            .services
            .get("com.apple.internal.dt.coredevice.untrusted.tunnelservice")
            .ok_or("The iPhone's pairing service isn't available.")?;
        let ts_stream = adapter.connect(ts.port).await.map_err(err)?;
        let mut conn = RemoteXpcClient::new(ts_stream).await.map_err(err)?;
        conn.do_handshake().await.map_err(err)?;
        let _ = conn.recv_root().await;

        let host = "Loci Desktop";
        let mut rpf = RpPairingFile::generate(host);
        let mut rpc = RemotePairingClient::new(conn, host);
        rpc.connect(&mut rpf, async || "000000".to_string())
            .await
            .map_err(|e| format!("Pairing didn't finish. Unlock the iPhone, tap Trust if asked, and try again. ({e:?})"))?;
        rpf.write_to_file(path).await.map_err(err)
    }

    /// Sets (or moves) the phone's location. A background task keeps the
    /// connection open and re-sends it, because iOS drops a simulated location
    /// as soon as the connection closes.
    pub async fn set_location(&self, udid: &str, lat: f64, lon: f64) -> Result<(), String> {
        let mut sessions = self.sessions.lock().await;
        if let Some(tx) = sessions.get(udid)
            && tx.send(Some((lat, lon))).is_ok()
        {
            return Ok(());
        }
        let (tx, rx) = watch::channel(Some((lat, lon)));
        let (ready_tx, ready_rx) = tokio::sync::oneshot::channel();
        let p = provider(udid).await?;
        // Its own thread and runtime: idevice's DVT client future isn't Send.
        std::thread::spawn(move || {
            match tokio::runtime::Builder::new_current_thread().enable_all().build() {
                Ok(rt) => rt.block_on(run_session(p, rx, ready_tx)),
                Err(e) => {
                    let _ = ready_tx.send(Err(err(e)));
                }
            }
        });
        match ready_rx.await {
            Ok(Ok(())) => {
                sessions.insert(udid.to_string(), tx);
                Ok(())
            }
            Ok(Err(e)) => Err(e),
            Err(_) => Err("The connection to the iPhone closed.".into()),
        }
    }

    /// Stops simulating and gives the phone its real location back.
    pub async fn stop(&self, udid: &str) -> Result<(), String> {
        if let Some(tx) = self.sessions.lock().await.remove(udid) {
            let _ = tx.send(None);
            // Give the task a moment to send "clear".
            tokio::time::sleep(Duration::from_millis(600)).await;
        }
        Ok(())
    }

    pub async fn is_running(&self, udid: &str) -> bool {
        self.sessions.lock().await.get(udid).is_some_and(|tx| !tx.is_closed())
    }
}

async fn run_session(
    p: UsbmuxdProvider,
    mut rx: watch::Receiver<Option<(f64, f64)>>,
    ready: tokio::sync::oneshot::Sender<Result<(), String>>,
) {
    const NO_SERVICE: &str = "Location service unavailable. Finish the Setup steps first (Developer Mode and developer image).";

    // Sends the error to whoever is waiting and ends the task.
    macro_rules! tryq {
        ($e:expr, $msg:expr) => {
            match $e {
                Ok(v) => v,
                Err(e) => {
                    let _ = ready.send(Err(format!("{} ({e:?})", $msg)));
                    return;
                }
            }
        };
    }

    // iOS 17 and newer: DVT over the CoreDevice tunnel (userspace TCP, no admin rights).
    if let Ok(proxy) = CoreDeviceProxy::connect(&p).await {
        let rsd_port = proxy.tunnel_info().server_rsd_port;
        let adapter = tryq!(proxy.create_software_tunnel(), "Couldn't open the tunnel to the iPhone");
        let mut adapter = adapter.to_async_handle();
        let stream = tryq!(adapter.connect(rsd_port).await, "Couldn't reach the iPhone");
        let mut handshake = tryq!(RsdHandshake::new(stream).await, "Couldn't reach the iPhone");
        let mut server = tryq!(RemoteServerClient::connect_rsd(&mut adapter, &mut handshake).await, NO_SERVICE);
        tryq!(server.read_message(0).await, NO_SERVICE);
        let mut client = tryq!(LocationSimulationClient::new(&mut server).await, NO_SERVICE);
        let first = *rx.borrow_and_update();
        if let Some((lat, lon)) = first {
            tryq!(client.set(lat, lon).await, "The iPhone didn't accept the location");
        }
        let _ = ready.send(Ok(()));

        let mut current = first;
        let mut keepalive = tokio::time::interval(Duration::from_secs(5));
        loop {
            tokio::select! {
                changed = rx.changed() => {
                    if changed.is_err() { break; }
                    current = *rx.borrow_and_update();
                    match current {
                        Some((lat, lon)) => { if client.set(lat, lon).await.is_err() { break; } }
                        None => break,
                    }
                }
                _ = keepalive.tick() => {
                    if let Some((lat, lon)) = current
                        && client.set(lat, lon).await.is_err()
                    {
                        break;
                    }
                }
            }
        }
        let _ = client.clear().await;
        return;
    }

    // Older iOS: the classic simulate-location service (needs the developer image).
    let mut client = tryq!(LocationSimulationService::connect(&p).await, NO_SERVICE);
    let first = *rx.borrow_and_update();
    if let Some((lat, lon)) = first {
        tryq!(client.set(&lat.to_string(), &lon.to_string()).await, "The iPhone didn't accept the location");
    }
    let _ = ready.send(Ok(()));
    while rx.changed().await.is_ok() {
        let target = *rx.borrow_and_update();
        match target {
            Some((lat, lon)) => {
                if client.set(&lat.to_string(), &lon.to_string()).await.is_err() {
                    break;
                }
            }
            None => break,
        }
    }
    let _ = client.clear().await;
}
