pub mod globalpac_auth;
pub mod globalpac_continuo;
pub mod globalpac_preview;
pub mod globalpac_update;

#[cfg(test)]
mod apply_ps1 {
    use crate::globalpac_update::{
        install_window_title, ACESSO_DISPLAY_NAME, ACESSO_TECHNICAL_NAME, ACESSO_UPDATE_PREFIX,
    };

    /// Literal wide do main.cpp no bloco do Acesso, do jeito que o fonte grava.
    fn titulo_nativo_do_instalador(ps1: &str) -> &str {
        let bloco = ps1
            .split_once(r#"if (app_name.find(L"Acesso") != std::wstring::npos)"#)
            .expect("bloco do Acesso")
            .1;
        let depois = bloco
            .split_once(r#"window_title = L""#)
            .expect("titulo nativo")
            .1;
        depois.split_once('"').expect("fim do literal").0
    }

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
        let titulo = titulo_nativo_do_instalador(ps1);
        assert!(!titulo.contains('\\'));
        assert_eq!(titulo, install_window_title(ACESSO_TECHNICAL_NAME));
        assert!(ps1.contains(r#"window_title = app_name + L" - Install";"#));
        assert!(!ps1.contains(r#"app_name = L"Globalpac Conecta"#));
    }

    /// Senha de admin do cliente completo (TI): instalar e desinstalar usam a regra
    /// "tudo menos o Suporte", e a tela de instalacao usa a mesma regra no Dart.
    #[test]
    fn senha_de_admin_vale_para_acesso_e_cliente_completo() {
        let ps1 = include_str!("../../apply.ps1");
        assert!(ps1.contains(
            "pub fn globalpac_requires_admin_password() -> bool {\n    !globalpac_is_suporte()\n}"
        ));
        // Gate da instalacao, conferencia da tela e desinstalacao.
        assert_eq!(ps1.matches("if !globalpac_requires_admin_password() {").count(), 3);
        assert!(ps1.contains(
            "(globalpac_requires_admin_password() && globalpac_check_admin(password, \"conferencia na tela\"))"
        ));
        assert!(ps1.contains("bool get globalpacAdminRequired => !globalpacAppName.contains('Suporte');"));
        // Getters, e nao inicializadores de campo: ler outro campo ali e erro de compilacao do Dart.
        assert!(!ps1.contains("final bool globalpacAcesso = globalpacAppName"));
        assert!(!ps1.contains("final bool globalpacAdminRequired = globalpacAppName"));
        assert!(!ps1.contains("if (globalpacAcesso)\n                TextField("));
    }

    /// Previa no app da TI (#20): telas em brand/flutter, poucas ancoras de uma linha,
    /// so no cliente completo, e a imagem nunca vai para o disco.
    #[test]
    fn previa_no_app_da_ti_so_no_cliente_completo_e_sem_gravar_imagem() {
        let ps1 = include_str!("../../apply.ps1");
        let servico = include_str!("../../flutter/globalpac_preview.dart");
        let tela = include_str!("../../flutter/globalpac_preview_ui.dart");

        // Arquivos proprios copiados, e as ancoras de uma linha na agenda.
        assert!(ps1.contains(r#"flutter\globalpac_preview.dart"#));
        assert!(ps1.contains(r#"flutter\globalpac_preview_ui.dart"#));
        for ancora in [
            ".globalpacPrevia(widget.peer, widget.tab);",
            "globalpacPreviewMenuItem(peer, super.menuPadding)",
            "const GlobalpacPreviewChave(),",
            "GlobalpacPreview.instance.lembrarMaquina(profile);",
        ] {
            assert_eq!(ps1.matches(ancora).count(), 1, "{ancora}");
        }
        // Ancoras de uma linha so: assim o checkout com CRLF do Windows nao quebra.
        let bloco = ps1
            .split_once("# Previa da tela no app da TI")
            .expect("bloco da previa no app")
            .1;
        for linha in bloco.lines().filter(|l| l.starts_with("Replace-Once")) {
            assert!(!linha.contains("@'"), "{linha}");
        }

        // Nao aparece no Suporte nem no Conecta.
        assert!(servico.contains("!nome.contains('Suporte') && !nome.contains('Acesso')"));
        assert!(servico.contains("if (isWeb || !isDesktop) return false;"));
        for peca in [&servico, &tela] {
            // A tela so existe se clienteCompleto, e o cartao so na agenda.
            assert!(peca.contains("clienteCompleto"));
        }
        assert!(tela.contains("widget.tab == PeerTabIndex.ab && GlobalpacPreview.clienteCompleto"));

        // Regras do modo automatico: desligado, 15 s, 12 cartoes, so com foco, so visiveis.
        assert!(servico.contains("final RxBool automatico = false.obs;"));
        assert!(servico.contains("globalpacPreviewIntervaloS = 15;"));
        assert!(servico.contains("globalpacPreviewMaxCartoes = 12;"));
        assert!(servico.contains("_appAtivo = state == AppLifecycleState.resumed;"));
        assert!(servico.contains("!alvo.visivel"));
        assert!(servico.contains("if (lista.length >= globalpacPreviewMaxCartoes) break;"));
        // Cada pessoa liga a sua: a opcao salva e por conta.
        assert!(servico.contains("'$globalpacPreviewOptionPrefix-$_conta'"));

        // A imagem fica so na memoria: nada de disco, nada de opcao, nada de log.
        for peca in [&servico, &tela] {
            for proibido in [
                "dart:io",
                "File(",
                "writeAsBytes",
                "SharedPreferences",
                "getTemporaryDirectory",
                "debugPrint(",
                "print(",
            ] {
                assert!(!peca.contains(proibido), "{proibido}");
            }
        }
        // A unica opcao gravada e a chave liga/desliga.
        assert_eq!(servico.matches("mainSetLocalOption").count(), 1);
        assert!(servico.contains("value: ligar ? 'Y' : 'N'"));
        // Modo clique audita pelo servidor: manda o modo e usa o pedido avulso.
        assert!(servico.contains("{'modo': 'clique'}"));
    }

    /// Previa da tela (#20): o apply.ps1 liga o modulo, o heartbeat e a captura.
    #[test]
    fn apply_liga_a_previa_so_no_conecta() {
        use crate::globalpac_preview::{HEARTBEAT_FIELD, RESPONSE_PATH};
        let ps1 = include_str!("../../apply.ps1");
        assert_eq!(HEARTBEAT_FIELD, "globalpac_preview");
        assert_eq!(RESPONSE_PATH, "/api/remoto/previa/resposta");
        assert!(ps1.contains(r#""rust\src\globalpac_preview.rs""#));
        assert!(ps1.contains("pub mod globalpac_preview;"));
        assert!(ps1.contains("rsp.remove(crate::globalpac_preview::HEARTBEAT_FIELD)"));
        // So o Conecta responde, e nunca grava a imagem em disco.
        let glue = ps1
            .split_once("pub fn globalpac_preview_handle(")
            .expect("glue da previa")
            .1;
        assert!(glue.trim_start().contains("if !globalpac_is_acesso() {"));
        let glue = glue.split_once("'@").expect("fim do here-string").0;
        for proibido in ["std::fs::", "File::create", "write_all", "save("] {
            assert!(!glue.contains(proibido), "{proibido}");
        }
        assert!(glue.contains("crate::globalpac_preview::response_url"));
        assert!(glue.contains("situacao.captura()"));
    }
}
