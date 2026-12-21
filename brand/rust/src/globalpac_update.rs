//! Avisos e intervalos do atualizador automático (issue #30).
//! Nome visível do Acesso (issue #24): Globalpac Conecta.
//!
//! Este arquivo não depende do RustDesk: o `brand/apply.ps1` copia ele para
//! `src/globalpac_update.rs`. Os textos e o tempo de espera ficam aqui, com teste.

/// Nome na janela, no atalho, na notificação e no rótulo do updater.
/// A identidade técnica do Acesso não usa este texto.
pub const ACESSO_DISPLAY_NAME: &str = "Globalpac Conecta";
/// APP_NAME, pasta, serviço e executável instalado.
pub const ACESSO_TECHNICAL_NAME: &str = "RustDesk-Globalpac-Acesso";
/// Prefixo dos arquivos da release e do updater. Não troca pelo nome comercial.
pub const ACESSO_UPDATE_PREFIX: &str = "Globalpac-Acesso";

/// Espera padrão depois do aviso, antes de instalar (1 a 2 minutos).
pub const NOTICE_DELAY_SECS_DEFAULT: u64 = 90;
/// Intervalo para revisar se a sessão remota já terminou.
pub const SESSION_POLL_SECS: u64 = 30;
/// Limites do `GLOBALPAC_UPDATE_NOTICE_SECS` (só para teste).
pub const NOTICE_DELAY_SECS_MIN: u64 = 5;
pub const NOTICE_DELAY_SECS_MAX: u64 = 600;

pub const KIND_AVAILABLE: &str = "available";
pub const KIND_UPDATED: &str = "updated";

/// Título da janela nativa de instalação no Windows (`main.cpp`).
/// O Acesso usa o nome visível. Os outros programas ficam com o nome técnico
/// e o sufixo em inglês que o RustDesk já gravava.
pub fn install_window_title(technical_name: &str) -> String {
    if technical_name.contains("Acesso") {
        format!("{ACESSO_DISPLAY_NAME} - Instalar")
    } else {
        format!("{technical_name} - Install")
    }
}

/// Nome visível do app nas notificações.
pub fn product_label(is_suporte: bool, is_acesso: bool) -> &'static str {
    if is_suporte {
        "Globalpac Suporte"
    } else if is_acesso {
        ACESSO_DISPLAY_NAME
    } else {
        "Globalpac"
    }
}

/// Comandos cmd do nome visível. No Acesso, o atalho e o nome em
/// "Aplicativos" passam a ser o nome comercial. Pasta, serviço e arquivo não entram.
/// `kind`: "install", "update" ou "uninstall". Nos outros programas, vazio.
pub fn visible_name_cmds(is_acesso: bool, kind: &str) -> String {
    if !is_acesso {
        return String::new();
    }
    let old = ACESSO_TECHNICAL_NAME;
    let name = ACESSO_DISPLAY_NAME;
    let programs = r"%ProgramData%\Microsoft\Windows\Start Menu\Programs";
    let startup = r"%ProgramData%\Microsoft\Windows\Start Menu\Programs\Startup";
    match kind {
        "install" | "update" => format!(
            "\
if exist \"%PUBLIC%\\Desktop\\{old}.lnk\" move /Y \"%PUBLIC%\\Desktop\\{old}.lnk\" \"%PUBLIC%\\Desktop\\{name}.lnk\"
if exist \"{programs}\\{old}\\{old}.lnk\" move /Y \"{programs}\\{old}\\{old}.lnk\" \"{programs}\\{old}\\{name}.lnk\"
if exist \"{programs}\\{old}\\Uninstall {old}.lnk\" move /Y \"{programs}\\{old}\\Uninstall {old}.lnk\" \"{programs}\\{old}\\Desinstalar {name}.lnk\"
if exist \"{startup}\\{old} Tray.lnk\" move /Y \"{startup}\\{old} Tray.lnk\" \"{startup}\\{name}.lnk\"
if exist \"{programs}\\{old}\" if not exist \"{programs}\\{name}\" move /Y \"{programs}\\{old}\" \"{programs}\\{name}\"
reg add \"HKEY_LOCAL_MACHINE\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{old}\" /f /v DisplayName /t REG_SZ /d \"{name}\"
reg add \"HKEY_LOCAL_MACHINE\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\{old}\" /f /v Publisher /t REG_SZ /d \"{name}\"
"
        ),
        "uninstall" => format!(
            "\
if exist \"%PUBLIC%\\Desktop\\{name}.lnk\" del /f /q \"%PUBLIC%\\Desktop\\{name}.lnk\"
if exist \"{startup}\\{name}.lnk\" del /f /q \"{startup}\\{name}.lnk\"
if exist \"{programs}\\{name}\" rd /s /q \"{programs}\\{name}\"
"
        ),
        _ => String::new(),
    }
}

/// Versão segura para ir na linha de comando e no texto da notificação.
pub fn is_safe_version(version: &str) -> bool {
    let version = version.trim();
    let len = version.len();
    (1..=32).contains(&len)
        && version
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '+' | '-' | '_'))
        && version.starts_with(|c: char| c.is_ascii_digit())
}

pub fn parse_notice_delay_secs(raw: Option<&str>) -> u64 {
    raw.and_then(|s| s.parse::<u64>().ok())
        .filter(|n| (NOTICE_DELAY_SECS_MIN..=NOTICE_DELAY_SECS_MAX).contains(n))
        .unwrap_or(NOTICE_DELAY_SECS_DEFAULT)
}

pub fn notice_available(product: &str, version: &str) -> String {
    format!("Nova versão {version} do {product} disponível. O app vai atualizar em instantes.")
}

pub fn notice_updated(product: &str, version: &str) -> String {
    format!("{product} atualizado para {version}.")
}

/// Título e corpo da notificação, ou None se a versão for inválida.
pub fn notification(
    kind: &str,
    version: &str,
    is_suporte: bool,
    is_acesso: bool,
) -> Option<(String, String)> {
    let version = version.trim();
    if !is_safe_version(version) {
        return None;
    }
    let product = product_label(is_suporte, is_acesso);
    let body = match kind {
        KIND_AVAILABLE => notice_available(product, version),
        KIND_UPDATED => notice_updated(product, version),
        _ => return None,
    };
    Some((product.to_owned(), body))
}


/// O que fazer quando o usuário abre um .exe extraído em AppData\Local
/// numa máquina onde o serviço já está instalado em Program Files.
/// No RustDesk 1.5.5, o IPC do serviço rejeita clientes com caminho diferente
/// do executável instalado (Peer executable path mismatch), travando a tela em
/// "Não está pronto" e "Senha de uso único: Gerando ...".
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InstalledLaunchAction {
    /// Não está instalado, ou já estamos rodando o executável instalado.
    ContinueNormal,
    /// Já está instalado com os mesmos binários (ou é o portátil): abre o instalado.
    LaunchInstalled,
    /// Instalável com binários diferentes da instalação atual: abre o instalador/atualizador.
    OpenInstaller,
}

pub fn decide_installed_launch(
    is_installed: bool,
    is_cur_exe_installed: bool,
    is_portatil: bool,
    same_install_files: bool,
) -> InstalledLaunchAction {
    if !is_installed || is_cur_exe_installed {
        return InstalledLaunchAction::ContinueNormal;
    }
    if is_portatil || same_install_files {
        InstalledLaunchAction::LaunchInstalled
    } else {
        InstalledLaunchAction::OpenInstaller
    }
}

/// Compara os binários principais do build (`librustdesk.dll` e `data/app.so`) entre
/// a pasta do executável atual e a pasta instalada.
pub fn same_install_binaries(dir_a: &std::path::Path, dir_b: &std::path::Path) -> bool {
    for rel in ["librustdesk.dll", "data/app.so"] {
        if !files_equal(&dir_a.join(rel), &dir_b.join(rel)) {
            return false;
        }
    }
    true
}

fn files_equal(a: &std::path::Path, b: &std::path::Path) -> bool {
    use std::io::Read;
    let (Ok(meta_a), Ok(meta_b)) = (std::fs::metadata(a), std::fs::metadata(b)) else {
        return false;
    };
    if !meta_a.is_file() || !meta_b.is_file() || meta_a.len() != meta_b.len() {
        return false;
    }
    let (Ok(mut fa), Ok(mut fb)) = (std::fs::File::open(a), std::fs::File::open(b)) else {
        return false;
    };
    let mut buf_a = [0u8; 64 * 1024];
    let mut buf_b = [0u8; 64 * 1024];
    loop {
        let Ok(na) = fa.read(&mut buf_a) else {
            return false;
        };
        let Ok(nb) = fb.read(&mut buf_b) else {
            return false;
        };
        if na != nb || buf_a[..na] != buf_b[..nb] {
            return false;
        }
        if na == 0 {
            return true;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rotulos() {
        assert_eq!(product_label(true, false), "Globalpac Suporte");
        assert_eq!(product_label(false, true), "Globalpac Conecta");
        assert_eq!(product_label(false, true), ACESSO_DISPLAY_NAME);
        assert_eq!(product_label(false, false), "Globalpac");
        assert_eq!(product_label(true, true), "Globalpac Suporte");
        assert_ne!(ACESSO_DISPLAY_NAME, ACESSO_TECHNICAL_NAME);
        assert_ne!(ACESSO_DISPLAY_NAME, ACESSO_UPDATE_PREFIX);
        assert!(!ACESSO_UPDATE_PREFIX.contains(' '));
        assert!(!ACESSO_TECHNICAL_NAME.contains(' '));
    }

    #[test]
    fn titulo_da_janela_de_instalacao() {
        let acesso = install_window_title(ACESSO_TECHNICAL_NAME);
        assert_eq!(acesso, "Globalpac Conecta - Instalar");
        assert!(acesso.starts_with(ACESSO_DISPLAY_NAME));
        assert!(!acesso.contains(ACESSO_TECHNICAL_NAME));
        assert!(!acesso.contains("RustDesk"));
        assert_eq!(
            install_window_title("RustDesk-Globalpac-Suporte"),
            "RustDesk-Globalpac-Suporte - Install"
        );
        assert_eq!(
            install_window_title("RustDesk-Globalpac"),
            "RustDesk-Globalpac - Install"
        );
    }

    #[test]
    fn nome_visivel_nao_mexe_na_identidade() {
        assert!(visible_name_cmds(false, "install").is_empty());
        assert!(visible_name_cmds(false, "uninstall").is_empty());
        assert!(visible_name_cmds(true, "outro").is_empty());

        let install = visible_name_cmds(true, "install");
        assert_eq!(install, visible_name_cmds(true, "update"));
        assert!(install.contains("Globalpac Conecta.lnk"));
        assert!(install.contains("RustDesk-Globalpac-Acesso.lnk"));
        assert!(install.contains("Desinstalar Globalpac Conecta.lnk"));
        assert!(install.contains("DisplayName"));
        assert!(install.contains("Publisher"));
        assert!(install.contains(&format!("Uninstall\\{ACESSO_TECHNICAL_NAME}")));
        assert!(!install.contains("Program Files"));
        assert!(!install.contains("sc delete"));
        assert!(!install.contains("sc stop"));
        assert!(!install.contains("globalpac-acesso.txt"));

        let uninstall = visible_name_cmds(true, "uninstall");
        assert!(uninstall.contains("Globalpac Conecta.lnk"));
        assert!(uninstall.contains("rd /s /q"));
        assert!(!uninstall.contains("Program Files"));
        assert!(!uninstall.contains(ACESSO_TECHNICAL_NAME));
    }

    #[test]
    fn textos_da_issue() {
        let (title, body) = notification(KIND_AVAILABLE, "1.5.10", true, false).unwrap();
        assert_eq!(title, "Globalpac Suporte");
        assert_eq!(
            body,
            "Nova versão 1.5.10 do Globalpac Suporte disponível. O app vai atualizar em instantes."
        );
        let (title, body) = notification(KIND_UPDATED, "1.5.10", true, false).unwrap();
        assert_eq!(title, "Globalpac Suporte");
        assert_eq!(body, "Globalpac Suporte atualizado para 1.5.10.");
        let (_, body) = notification(KIND_AVAILABLE, "1.5.10", false, true).unwrap();
        assert!(body.contains("Globalpac Conecta"));
        assert!(!body.contains("Globalpac Acesso"));
        let (_, body) = notification(KIND_UPDATED, "1.5.10", false, false).unwrap();
        assert_eq!(body, "Globalpac atualizado para 1.5.10.");
    }

    #[test]
    fn versao_segura() {
        assert!(is_safe_version("1.5.10"));
        assert!(is_safe_version("1.5.3+71"));
        assert!(!is_safe_version(""));
        assert!(!is_safe_version("1.5.10 && notepad"));
        assert!(!is_safe_version("/etc/passwd"));
        assert!(!is_safe_version("v1.5.10"));
        assert!(!is_safe_version(&"1".repeat(33)));
        assert!(notification(KIND_AVAILABLE, "1.5.10 && x", false, false).is_none());
        assert!(notification("outro", "1.5.10", false, false).is_none());
    }

    #[test]
    fn espera_padrao_e_limites() {
        assert_eq!(parse_notice_delay_secs(None), 90);
        assert_eq!(parse_notice_delay_secs(Some("120")), 120);
        assert_eq!(parse_notice_delay_secs(Some("5")), 5);
        assert_eq!(parse_notice_delay_secs(Some("4")), 90);
        assert_eq!(parse_notice_delay_secs(Some("601")), 90);
        assert_eq!(parse_notice_delay_secs(Some("abc")), 90);
        assert!(NOTICE_DELAY_SECS_DEFAULT >= 60 && NOTICE_DELAY_SECS_DEFAULT <= 120);
    }

    #[test]
    fn decisao_ao_abrir_exe_com_servico_ja_instalado() {
        // Nao instalado ou ja rodando de Program Files -> fluxo normal.
        assert_eq!(
            decide_installed_launch(false, false, false, false),
            InstalledLaunchAction::ContinueNormal
        );
        assert_eq!(
            decide_installed_launch(true, true, false, false),
            InstalledLaunchAction::ContinueNormal
        );
        // Ja instalado, mas aberto de AppData\Local com mesmos binarios -> abre instalado.
        assert_eq!(
            decide_installed_launch(true, false, false, true),
            InstalledLaunchAction::LaunchInstalled
        );
        // Portatil aberto numa maquina ja instalada -> abre instalado (evita IPC rejeitado).
        assert_eq!(
            decide_installed_launch(true, false, true, false),
            InstalledLaunchAction::LaunchInstalled
        );
        // Instalavel com versao/binarios novos -> abre instalador para atualizar Program Files.
        assert_eq!(
            decide_installed_launch(true, false, false, false),
            InstalledLaunchAction::OpenInstaller
        );
    }

    #[test]
    fn compara_binarios_instalados() {
        let base = std::env::temp_dir().join(format!("gp-launch-test-{}", std::process::id()));
        let dir_a = base.join("a");
        let dir_b = base.join("b");
        let _ = std::fs::remove_dir_all(&base);
        std::fs::create_dir_all(dir_a.join("data")).unwrap();
        std::fs::create_dir_all(dir_b.join("data")).unwrap();

        assert!(!same_install_binaries(&dir_a, &dir_b));

        std::fs::write(dir_a.join("librustdesk.dll"), b"dll-v1").unwrap();
        std::fs::write(dir_a.join("data/app.so"), b"app-v1").unwrap();
        std::fs::write(dir_b.join("librustdesk.dll"), b"dll-v1").unwrap();
        std::fs::write(dir_b.join("data/app.so"), b"app-v1").unwrap();
        assert!(same_install_binaries(&dir_a, &dir_b));

        // Muda so o app.so (ex.: nova release Flutter) -> detecta diferenca.
        std::fs::write(dir_b.join("data/app.so"), b"app-v2").unwrap();
        assert!(!same_install_binaries(&dir_a, &dir_b));

        let _ = std::fs::remove_dir_all(&base);
    }
}
