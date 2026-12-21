//! Acesso contínuo opt-in no Globalpac-Suporte instalado (#55).
//! Lógica pura, testada aqui com `cargo test`. A cola com o RustDesk fica no apply.ps1.

/// Opção gravada pelo serviço: "Y" enquanto o cliente deixa o acesso contínuo ligado.
pub const OPTION_ATIVO: &str = "globalpac-acesso-continuo";
/// Agenda (grupo) separada no Console para as máquinas de clientes recorrentes.
pub const AB_CLIENTES: &str = "Clientes";
/// Campos do heartbeat que levam o estado ao Console a cada envio (e assim repetem se falhar).
pub const HEARTBEAT_ESTADO: &str = "globalpac-clientes";
pub const HEARTBEAT_SENHA: &str = "globalpac-clientes-senha";

pub const SENHA_MIN: usize = 8;
pub const SENHA_MAX: usize = 64;

/// Comandos que a tela manda por `mainGetCommon`.
pub const CMD_ESTADO: &str = "globalpac-continuo-estado";
pub const CMD_ATIVAR: &str = "globalpac-continuo-ativar:";
pub const CMD_REVOGAR: &str = "globalpac-continuo-revogar";

/// Só o Suporte instalado no Windows. Portátil, AppImage, Conecta e cliente completo ficam de fora.
pub fn disponivel(windows: bool, suporte: bool, portatil: bool, instalado: bool) -> bool {
    windows && suporte && !portatil && instalado
}

/// Senha fixa aceita: de 8 a 64 caracteres, sem espaço nas pontas, sem caractere de controle
/// e com pelo menos uma letra e um número.
pub fn senha_valida(senha: &str) -> bool {
    let n = senha.chars().count();
    (SENHA_MIN..=SENHA_MAX).contains(&n)
        && senha.trim() == senha
        && !senha.chars().any(|c| c.is_control())
        && senha.chars().any(|c| c.is_alphabetic())
        && senha.chars().any(|c| c.is_numeric())
}

pub fn ativo(valor_opcao: &str) -> bool {
    valor_opcao == "Y"
}

/// Codifica a senha em hex para passar pela chave do `mainGetCommon` sem separador ambíguo.
pub fn hex_encode(s: &str) -> String {
    s.as_bytes().iter().map(|b| format!("{b:02x}")).collect()
}

pub fn hex_decode(hex: &str) -> Option<String> {
    if hex.len() % 2 != 0 || !hex.bytes().all(|b| b.is_ascii_hexdigit()) {
        return None;
    }
    let bytes = (0..hex.len())
        .step_by(2)
        .map(|i| u8::from_str_radix(&hex[i..i + 2], 16).unwrap_or(0))
        .collect::<Vec<u8>>();
    String::from_utf8(bytes).ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn so_o_suporte_instalado_no_windows() {
        assert!(disponivel(true, true, false, true));
        assert!(!disponivel(true, true, true, true)); // portátil
        assert!(!disponivel(true, true, false, false)); // ainda não instalado
        assert!(!disponivel(true, false, false, true)); // Conecta ou cliente completo
        assert!(!disponivel(false, true, false, true)); // Linux (AppImage)
    }

    #[test]
    fn senha_fixa_minima() {
        assert!(senha_valida("cliente2026"));
        assert!(senha_valida("Sup0rte Forte"));
        assert!(!senha_valida("abc123")); // curta
        assert!(!senha_valida("somenteletras"));
        assert!(!senha_valida("1234567890"));
        assert!(!senha_valida(" cliente2026"));
        assert!(!senha_valida("cliente2026\n"));
        assert!(!senha_valida(&format!("a1{}", "x".repeat(63))));
    }

    #[test]
    fn hex_ida_e_volta() {
        for s in ["cliente2026", "ção 12", "a+b/c="] {
            assert_eq!(hex_decode(&hex_encode(s)).as_deref(), Some(s));
        }
        assert_eq!(hex_decode("abc"), None);
        assert_eq!(hex_decode("zz"), None);
    }

    #[test]
    fn ativo_so_com_y() {
        assert!(ativo("Y"));
        assert!(!ativo(""));
        assert!(!ativo("N"));
    }
}
