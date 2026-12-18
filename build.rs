//! Windows 可执行文件需要内嵌图标资源，任务栏、资源管理器与快捷方式都从这里取图。

use std::path::PathBuf;
use std::process::Command;

fn main() {
    println!("cargo:rerun-if-changed=assets/icon.ico");
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }

    let out = PathBuf::from(std::env::var("OUT_DIR").expect("OUT_DIR"));
    let script = out.join("app-icon.rc");
    std::fs::write(&script, "1 ICON \"assets/icon.ico\"\n").expect("write app-icon.rc");

    let Some(rc) = find_rc() else {
        println!("cargo:warning=rc.exe not found; the executable gets no icon");
        return;
    };
    let resource = out.join("app-icon.res");
    let status = Command::new(rc)
        .arg("/nologo")
        .arg(format!("/fo{}", resource.display()))
        .arg(&script)
        .status()
        .expect("run rc.exe");
    if !status.success() {
        panic!("rc.exe failed to compile assets/icon.ico");
    }
    println!("cargo:rustc-link-arg={}", resource.display());
}

/// rc.exe 与 MSVC 链接器同属 Windows SDK，按版本目录从高到低找 x64 版本。
fn find_rc() -> Option<PathBuf> {
    let kits = std::env::var_os("ProgramFiles(x86)").map(PathBuf::from)?;
    let bin = kits.join("Windows Kits").join("10").join("bin");
    let mut versions: Vec<PathBuf> = std::fs::read_dir(bin)
        .ok()?
        .filter_map(Result::ok)
        .map(|entry| entry.path().join("x64").join("rc.exe"))
        .filter(|path| path.is_file())
        .collect();
    versions.sort();
    versions.pop()
}
