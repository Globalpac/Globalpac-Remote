//! Avisos e intervalos do atualizador automático (issue #30).
//!
//! Este arquivo não depende do RustDesk: o `brand/apply.ps1` copia ele para
//! `src/globalpac_update.rs`. Os textos e o tempo de espera ficam aqui, com teste.

/// Espera padrão depois do aviso, antes de instalar (1 a 2 minutos).
pub const NOTICE_DELAY_SECS_DEFAULT: u64 = 90;
/// Intervalo para revisar se a sessão remota já terminou.
pub const SESSION_POLL_SECS: u64 = 30;
/// Limites do `GLOBALPAC_UPDATE_NOTICE_SECS` (só para teste).
pub const NOTICE_DELAY_SECS_MIN: u64 = 5;
pub const NOTICE_DELAY_SECS_MAX: u64 = 600;

pub const KIND_AVAILABLE: &str = "available";
pub const KIND_UPDATED: &str = "updated";

/// Nome visível do app nas notificações.
pub fn product_label(is_suporte: bool, is_acesso: bool) -> &'static str {
    if is_suporte {
        "Globalpac Suporte"
    } else if is_acesso {
        "Globalpac Acesso"
    } else {
        "Globalpac"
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
pub fn notification(kind: &str, version: &str, is_suporte: bool, is_acesso: bool) -> Option<(String, String)> {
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
        assert_eq!(product_label(false, true), "Globalpac Acesso");
        assert_eq!(product_label(false, false), "Globalpac");
        assert_eq!(product_label(true, true), "Globalpac Suporte");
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
        assert!(body.contains("Globalpac Acesso"));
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
