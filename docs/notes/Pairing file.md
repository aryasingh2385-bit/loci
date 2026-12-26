# Pairing file

Pairing proves Loci is allowed to use the iPhone's developer services. On iOS 27 or later you pair on
the phone with a 6-digit code ([[README]] section 5.1), and Loci saves the result by itself. Needs
Loci 1.0.8.

You only need a file from a computer on older iOS versions, or if pairing on the phone doesn't work:

1. Plug in the iPhone and unlock it.
2. On Windows, use [[DESKTOP|Loci Desktop]] (Setup ▸ Save pairing file). On a Mac, use
   [idevice_pair](https://github.com/jkcoxson/idevice_pair/releases) and choose Remote pairing, also
   called RPPairing.
3. Send the file to the phone with AirDrop, iCloud Drive or email, and open it with Loci. You can also
   tap *Use a pairing file instead* in Loci's setup screen.
4. Delete the other copies.

Treat the file like a key to your phone and never share or upload it. Loci stores the pairing privately
and keeps it out of backups. It stops working if you reset the phone, turn off Developer Mode or change
the passcode, and then you pair again.

## Related
- [[Whole iPhone mode]] needs it
- Up: [[Loci]]
