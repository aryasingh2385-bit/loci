mod device;

use device::{Device, Engine, Status};
use tauri::{Manager, State};

#[tauri::command]
async fn devices(engine: State<'_, Engine>) -> Result<Vec<Device>, String> {
    engine.devices().await
}

#[tauri::command]
async fn status(engine: State<'_, Engine>, udid: String) -> Result<Status, String> {
    engine.status(&udid).await
}

#[tauri::command]
async fn pair(engine: State<'_, Engine>, udid: String) -> Result<(), String> {
    engine.pair(&udid).await
}

#[tauri::command]
async fn reveal_developer_mode(engine: State<'_, Engine>, udid: String) -> Result<(), String> {
    engine.reveal_developer_mode(&udid).await
}

#[tauri::command]
async fn mount_image(app: tauri::AppHandle, engine: State<'_, Engine>, udid: String) -> Result<(), String> {
    let cache = app.path().app_cache_dir().map_err(|e| e.to_string())?.join("ddi");
    engine.mount_image(&udid, cache).await
}

#[tauri::command]
async fn export_pairing(engine: State<'_, Engine>, udid: String, path: String) -> Result<(), String> {
    engine.export_pairing(&udid, path.into()).await
}

#[tauri::command]
async fn set_location(engine: State<'_, Engine>, udid: String, lat: f64, lon: f64) -> Result<(), String> {
    if !(-90.0..=90.0).contains(&lat) || !(-180.0..=180.0).contains(&lon) {
        return Err("That isn't a valid place.".into());
    }
    engine.set_location(&udid, lat, lon).await
}

#[tauri::command]
async fn stop(engine: State<'_, Engine>, udid: String) -> Result<(), String> {
    engine.stop(&udid).await
}

#[tauri::command]
async fn is_running(engine: State<'_, Engine>, udid: String) -> Result<bool, String> {
    Ok(engine.is_running(&udid).await)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_opener::init())
        .manage(Engine::default())
        .invoke_handler(tauri::generate_handler![
            devices,
            status,
            pair,
            reveal_developer_mode,
            mount_image,
            export_pairing,
            set_location,
            stop,
            is_running
        ])
        .run(tauri::generate_context!())
        .expect("error while running Loci Desktop");
}
