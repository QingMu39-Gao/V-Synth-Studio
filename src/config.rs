//! 应用配置与可写数据目录。
//!
//! 安装目录只承载二进制与只读资源（`assets/`、`data/resources.json`）。配置、日志、
//! 缓存、外部组件与模型写入用户数据目录，安装目录只读时也能运行。

use std::fs;
use std::path::PathBuf;
use std::sync::OnceLock;

use serde::{Deserialize, Serialize};

use crate::i18n::Language;

static EXTENSIONS_ROOT: OnceLock<PathBuf> = OnceLock::new();

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum ThemePreference {
    #[default]
    System,
    Light,
    Dark,
}

impl ThemePreference {
    pub const ALL: [Self; 3] = [Self::System, Self::Light, Self::Dark];

    pub fn key(self) -> &'static str {
        match self {
            Self::System => "system",
            Self::Light => "light",
            Self::Dark => "dark",
        }
    }
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct Config {
    #[serde(default)]
    pub theme: ThemePreference,
    #[serde(default)]
    pub language: Language,
    #[serde(default)]
    pub output_dir: String,
    #[serde(default)]
    pub download_dir: String,
    #[serde(default)]
    pub ext_dir: String,
    #[serde(default)]
    pub convert_options: crate::services::libresvip::Options,
    #[serde(default)]
    pub ignored_update: Option<String>,
}

impl Config {
    /// A dismissed version only silences that version; the next release asks
    /// again, which is why this stores a version and not a flag.
    pub fn update_ignored(&self, version: &str) -> bool {
        self.ignored_update.as_deref() == Some(version)
    }

    pub fn load() -> Self {
        let path = config_path();
        let Ok(text) = fs::read_to_string(&path) else {
            return Self::default();
        };
        serde_json::from_str(&text).unwrap_or_else(|err| {
            eprintln!("读取配置失败（{}）：{err}", path.display());
            Self::default()
        })
    }

    pub fn save(&self) -> Result<(), String> {
        let path = config_path();
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent)
                .map_err(|err| format!("创建配置目录失败（{}）：{err}", parent.display()))?;
        }
        let text =
            serde_json::to_string_pretty(self).map_err(|err| format!("序列化配置失败：{err}"))?;
        fs::write(&path, text).map_err(|err| format!("写入配置失败（{}）：{err}", path.display()))
    }
}

pub fn app_root() -> PathBuf {
    root()
}

/// 可写数据的根：调试构建在仓库 `data/`，发布构建在平台用户数据目录。
pub fn data_dir() -> PathBuf {
    data_root()
}

pub fn tools_dir() -> PathBuf {
    data_dir().join("tools")
}

pub fn logs_dir() -> PathBuf {
    data_dir().join("logs")
}

pub fn set_extensions_root(ext_dir: &str) {
    let _ = EXTENSIONS_ROOT.set(extensions_root_for(ext_dir));
}

pub fn extensions_root() -> PathBuf {
    EXTENSIONS_ROOT.get().cloned().unwrap_or_else(data_dir)
}

fn extensions_root_for(ext_dir: &str) -> PathBuf {
    let trimmed = ext_dir.trim();
    if trimmed.is_empty() {
        data_dir()
    } else {
        PathBuf::from(trimmed)
    }
}

pub fn config_path() -> PathBuf {
    data_dir().join("config.json")
}

#[cfg(debug_assertions)]
fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

#[cfg(not(debug_assertions))]
fn root() -> PathBuf {
    std::env::current_exe()
        .ok()
        .and_then(|path| path.parent().map(PathBuf::from))
        .unwrap_or_else(|| PathBuf::from("."))
}

#[cfg(debug_assertions)]
fn data_root() -> PathBuf {
    root().join("data")
}

#[cfg(not(debug_assertions))]
fn data_root() -> PathBuf {
    user_data_dir().unwrap_or_else(|| root().join("data"))
}

#[cfg(not(debug_assertions))]
fn user_data_dir() -> Option<PathBuf> {
    let base = if cfg!(windows) {
        std::env::var_os("LOCALAPPDATA")
            .map(PathBuf::from)
            .map(|base| base.join("V-Synth-Studio"))
    } else if cfg!(target_os = "macos") {
        std::env::var_os("HOME").map(|home| {
            PathBuf::from(home)
                .join("Library")
                .join("Application Support")
                .join("v-synth-studio")
        })
    } else {
        std::env::var_os("XDG_DATA_HOME")
            .map(PathBuf::from)
            .or_else(|| {
                std::env::var_os("HOME")
                    .map(|home| PathBuf::from(home).join(".local").join("share"))
            })
            .map(|base| base.join("v-synth-studio"))
    };
    base
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extension_root_uses_the_configured_folder_or_data() {
        assert_eq!(extensions_root_for(""), data_dir());
        assert_eq!(
            extensions_root_for(" D:\\Packs "),
            PathBuf::from("D:\\Packs")
        );
    }

    #[test]
    fn ignoring_an_update_silences_only_that_version() {
        let config: Config = serde_json::from_str("{}").unwrap();
        assert_eq!(config.ignored_update, None);
        assert!(!config.update_ignored("1.6.0"));
        let config = Config {
            ignored_update: Some("1.6.0".to_string()),
            ..Default::default()
        };
        assert!(config.update_ignored("1.6.0"));
        assert!(!config.update_ignored("1.6.1"));
    }
}
