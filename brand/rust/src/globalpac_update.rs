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
}
