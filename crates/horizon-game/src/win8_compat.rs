//! Windows 8/8.1 compatibility shims.
//!
//! Modern Rust's prebuilt `std` statically imports these Windows 10 Kernel32
//! exports, so the loader refuses to start the executable on Windows 8/8.1.
//! Defining local fallbacks here resolves those symbols at link time instead
//! of adding them to the PE import table. They only make the Windows 10-only
//! CPU-set feature report "unavailable"; the standard library falls back to
//! the older processor APIs.

#![allow(unsafe_code)]

#[unsafe(no_mangle)]
pub extern "system" fn GetSystemCpuSetInformation() -> u32 {
    0
}

#[unsafe(no_mangle)]
pub extern "system" fn GetProcessDefaultCpuSets() -> u32 {
    0
}

#[unsafe(no_mangle)]
pub extern "system" fn GetThreadSelectedCpuSets() -> u32 {
    0
}

#[unsafe(no_mangle)]
pub extern "system" fn SetThreadSelectedCpuSets() -> u32 {
    0
}
