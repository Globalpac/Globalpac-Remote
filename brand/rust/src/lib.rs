pub mod globalpac_auth;
pub mod globalpac_update;

#[cfg(test)]
mod apply_ps1 {
    use crate::globalpac_update::{
        ACESSO_DISPLAY_NAME, ACESSO_TECHNICAL_NAME, ACESSO_UPDATE_PREFIX,
    };

    /// O apply.ps1 é copiado para o RustDesk. Este teste fica fora do arquivo
    /// copiado para não quebrar o `cargo test` de lá.
    #[test]
    fn apply_mantem_acesso_tecnico_e_senha_oculta() {
        let ps1 = include_str!("../../apply.ps1");
        assert!(ps1.contains(ACESSO_DISPLAY_NAME));
        assert!(ps1.contains(
            "pub const GLOBALPAC_ACESSO_APP_NAME: &str = crate::globalpac_update::ACESSO_TECHNICAL_NAME;"
        ));
        assert!(ps1.contains("crate::globalpac_update::ACESSO_UPDATE_PREFIX"));
        assert!(ps1.contains(ACESSO_TECHNICAL_NAME));
        assert!(ps1.contains("globalpac-acesso.txt"));
        assert!(ps1.contains("disable-settings"));
        assert!(ps1.contains("disable-change-permanent-password"));
        assert!(ps1.contains("use-permanent-password"));
        assert_eq!(ps1.matches("conn-type").count(), 1);
        assert!(ps1.contains("\"conn-type\".to_owned(), \"incoming\".to_owned()"));
        assert!(!ps1.contains("APP_NAME.write().unwrap() = \"Globalpac Conecta\""));
        assert!(!ps1.contains("Globalpac-Conecta"));
        assert!(ps1.contains(ACESSO_UPDATE_PREFIX));
        // Janela nativa do instalador: so o Acesso troca o titulo visivel.
        // O app_name tecnico continua na busca da janela ja aberta.
        assert!(ps1.contains("install_window_title"));
        assert!(ps1.contains(r#"app_name.find(L"Acesso") != std::wstring::npos"#));
        assert!(ps1.contains(r#"window_title = L"Globalpac Conecta - Instal\u00E1r";"#));
        assert!(ps1.contains(r#"window_title = app_name + L" - Install";"#));
        assert!(!ps1.contains(r#"app_name = L"Globalpac Conecta"#));
    }
}
