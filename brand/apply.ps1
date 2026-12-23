param(
    [Parameter(Mandatory = $true)]
    [string]$BrandDir
)

$ErrorActionPreference = "Stop"

function Replace-Once {
    param(
        [string]$Path,
        [string]$Old,
        [string]$New
    )
    $text = [System.IO.File]::ReadAllText($Path)
    $count = ([regex]::Matches($text, [regex]::Escape($Old))).Count
    if ($count -ne 1) {
        throw "Esperava 1 ocorrencia em ${Path}, achei ${count}: ${Old}"
    }
    $updated = $text.Replace($Old, $New)
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($Path, $updated, $utf8)
}

function Replace-Regex-Once {
    param(
        [string]$Path,
        [string]$Pattern,
        [string]$Replacement
    )
    $text = [System.IO.File]::ReadAllText($Path)
    $count = ([regex]::Matches($text, $Pattern)).Count
    if ($count -ne 1) {
        throw "Esperava 1 ocorrencia em ${Path}, achei ${count}: ${Pattern}"
    }
    $updated = [regex]::Replace($text, $Pattern, $Replacement, 1)
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($Path, $updated, $utf8)
}

$root = (Get-Location).Path
$brand = (Resolve-Path $BrandDir).Path

function Join-Root {
    param([string]$Relative)
    # Parte caminhos com \ ou / para o pwsh no Linux aplicar a marca.
    $p = $root
    foreach ($part in ($Relative -split '[\\/]+')) {
        if ($part -ne '') { $p = Join-Path $p $part }
    }
    return $p
}

Replace-Once `
    -Path (Join-Root "libs\hbb_common\src\config.rs") `
    -Old 'RwLock::new("RustDesk".to_owned())' `
    -New 'RwLock::new("RustDesk-Globalpac".to_owned())'

Replace-Once `
    -Path (Join-Root "libs\hbb_common\src\config.rs") `
    -Old '&["rs-ny.rustdesk.com"]' `
    -New '&["rustdesk.globalpac.com.br"]'

Replace-Once `
    -Path (Join-Root "libs\hbb_common\src\config.rs") `
    -Old 'OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=' `
    -New 'kwrVksGnr7O5FGpxqiPTGWKsi2mksEtI7B1DvoHfykc='

$runner = Join-Root "flutter\windows\runner\Runner.rc"
# FileDescription e o nome que o alerta do Firewall do Windows mostra (#46). O APP_NAME tecnico nao muda.
Replace-Once -Path $runner -Old 'VALUE "FileDescription", "RustDesk Remote Desktop"' -New 'VALUE "FileDescription", "Globalpac"'
Replace-Once -Path $runner -Old 'VALUE "ProductName", "RustDesk"' -New 'VALUE "ProductName", "Globalpac"'

# Os textos traduzidos trocam "RustDesk" pelo nome do produto (Globalpac, Globalpac Suporte ou
# Globalpac Conecta), e nao pelo APP_NAME tecnico RustDesk-Globalpac* (#46).
Replace-Once `
    -Path (Join-Root "src\lang.rs") `
    -Old 'let app_name = crate::get_app_name();' `
    -New 'let app_name = crate::common::globalpac_product_label().to_owned();'
Replace-Once -Path $runner -Old 'VALUE "CompanyName", "Purslane Tech Pte. Ltd."' -New 'VALUE "CompanyName", "Globalpac"'

# Copyright: Globalpac na frente, mantendo o credito do RustDesk (AGPL-3.0, ver NOTICE.md).
$copyright = 'Copyright © 2026 Globalpac. Baseado no RustDesk (AGPL-3.0), © Purslane Tech Pte. Ltd.'
Replace-Regex-Once -Path $runner -Pattern 'VALUE "LegalCopyright", "[^"]*"' -Replacement "VALUE `"LegalCopyright`", `"$copyright`""

# O .exe que se baixa e o empacotador (libs/portable). Os metadados dele vem do Cargo.toml
# pelo winres, nao do Runner.rc, e apareciam como "RustDesk Remote Desktop" nas propriedades.
$packer = Join-Root "libs\portable\Cargo.toml"
Replace-Once -Path $packer -Old 'description = "RustDesk Remote Desktop"' -New 'description = "Globalpac"'
Replace-Once -Path $packer -Old 'ProductName = "RustDesk"' -New 'ProductName = "Globalpac"'
Replace-Once -Path $packer -Old 'FileDescription = "RustDesk Remote Desktop"' -New 'FileDescription = "Globalpac"'
Replace-Regex-Once -Path $packer -Pattern 'LegalCopyright = "[^"]*"' -Replacement "LegalCopyright = `"$copyright`"`nCompanyName = `"Globalpac`""

Copy-Item (Join-Path $brand "app_icon.ico") (Join-Root "res\icon.ico") -Force
Copy-Item (Join-Path $brand "app_icon.ico") (Join-Root "res\tray-icon.ico") -Force
Copy-Item (Join-Path $brand "app_icon.ico") (Join-Root "flutter\windows\runner\resources\app_icon.ico") -Force
Copy-Item (Join-Path $brand "icon.png") (Join-Root "res\icon.png") -Force
Copy-Item (Join-Path $brand "icon.png") (Join-Root "flutter\assets\icon.png") -Force
Copy-Item (Join-Path $brand "logo.png") (Join-Root "flutter\assets\logo.png") -Force
Copy-Item (Join-Path $brand "logo.png") (Join-Root "flutter\assets\logo_light.png") -Force
Copy-Item (Join-Path $brand "logo_dark.png") (Join-Root "flutter\assets\logo_dark.png") -Force
Copy-Item (Join-Path $brand "globo-globalpac.png") (Join-Root "flutter\assets\globo-globalpac.png") -Force

$qsOld = 'exe.contains("-qs-") || exe.contains("-qs.exe") || exe.contains("_qs.exe")'
$qsNew = 'exe.contains("-qs-") || exe.contains("-qs.exe") || exe.contains("_qs.exe") || exe.contains("suporte")'
Replace-Once -Path (Join-Root "src\core_main.rs") -Old $qsOld -New $qsNew
# No empacotador so o Suporte portatil abre direto no modo Suporte; o instalavel segue para o instalador.
$qsPackerNew = 'exe.contains("-qs-") || exe.contains("-qs.exe") || exe.contains("_qs.exe") || (exe.contains("suporte") && exe.contains("portatil"))'
Replace-Once -Path (Join-Root "libs\portable\src\main.rs") -Old $qsOld -New $qsPackerNew

$common = Join-Root "src\common.rs"
$marker = @'
pub fn globalpac_support_marker_exists() -> bool {
    std::env::current_exe()
        .ok()
        .and_then(|exe| exe.parent().map(|dir| dir.join("globalpac-suporte.txt")))
        .map(|path| path.exists())
        .unwrap_or(false)
}

pub const GLOBALPAC_SUPPORT_APP_NAME: &str = "RustDesk-Globalpac-Suporte";

fn globalpac_portable_name_contains(word: &str) -> bool {
    std::env::var(PORTABLE_APPNAME_RUNTIME_ENV_KEY)
        .map(|value| value.to_lowercase().contains(word))
        .unwrap_or(false)
}

pub fn globalpac_is_suporte() -> bool {
    std::env::var("GLOBALPAC_SUPPORT").ok().as_deref() == Some("1")
        || globalpac_support_marker_exists()
        || globalpac_portable_name_contains("suporte")
        || std::env::current_exe()
            .ok()
            .and_then(|path| path.to_str().map(|value| value.to_lowercase().contains("suporte")))
            .unwrap_or(false)
}

pub fn globalpac_is_portatil() -> bool {
    globalpac_portable_name_contains("portatil")
}

pub fn globalpac_acesso_marker_exists() -> bool {
    std::env::current_exe()
        .ok()
        .and_then(|exe| exe.parent().map(|dir| dir.join("globalpac-acesso.txt")))
        .map(|path| path.exists())
        .unwrap_or(false)
}

pub const GLOBALPAC_ACESSO_APP_NAME: &str = crate::globalpac_update::ACESSO_TECHNICAL_NAME;

pub fn globalpac_is_acesso() -> bool {
    std::env::var("GLOBALPAC_ACESSO").ok().as_deref() == Some("1")
        || globalpac_acesso_marker_exists()
        || globalpac_portable_name_contains("acesso")
        || std::env::current_exe()
            .ok()
            .and_then(|path| path.to_str().map(|value| value.to_lowercase().contains("acesso")))
            .unwrap_or(false)
}

// Senha de admin para instalar e desinstalar: o Acesso (Conecta) e o cliente completo (TI). O Suporte nao pede.
pub fn globalpac_requires_admin_password() -> bool {
    !globalpac_is_suporte()
}

// Nome proprio do Suporte e do Acesso: separam IPC, config, log, registro e servico.
pub fn globalpac_apply_app_name() {
    if globalpac_is_suporte() {
        std::env::set_var("GLOBALPAC_SUPPORT", "1");
        *config::APP_NAME.write().unwrap() = GLOBALPAC_SUPPORT_APP_NAME.to_owned();
    } else if globalpac_is_acesso() {
        std::env::set_var("GLOBALPAC_ACESSO", "1");
        *config::APP_NAME.write().unwrap() = GLOBALPAC_ACESSO_APP_NAME.to_owned();
    }
}

// O Suporte instalavel abre o instalador quando ainda nao esta instalado.
pub fn globalpac_suporte_click_setup() -> bool {
    #[cfg(windows)]
    {
        globalpac_is_suporte() && !globalpac_is_portatil() && !crate::platform::is_installed()
    }
    #[cfg(not(windows))]
    {
        false
    }
}

// O Acesso abre o instalador quando ainda nao esta instalado, para criar o servico.
pub fn globalpac_acesso_click_setup() -> bool {
    #[cfg(windows)]
    {
        globalpac_is_acesso() && !crate::platform::is_installed()
    }
    #[cfg(not(windows))]
    {
        false
    }
}

// No Windows, se o servico ja esta instalado em Program Files mas o usuario abriu
// o .exe extraido em AppData\Local, o IPC do RustDesk 1.5.5 rejeita o caminho
// diferente (Peer executable path mismatch). Decide entre abrir o instalado direto
// ou abrir o instalador para atualizar Program Files.
pub fn globalpac_installed_launch_action() -> crate::globalpac_update::InstalledLaunchAction {
    #[cfg(windows)]
    {
        let is_installed = crate::platform::is_installed();
        let is_cur_installed = crate::platform::is_cur_exe_the_installed();
        if !is_installed || is_cur_installed {
            return crate::globalpac_update::InstalledLaunchAction::ContinueNormal;
        }
        let (_, _, _, installed_exe) = crate::platform::get_install_info();
        let same = std::env::current_exe()
            .ok()
            .and_then(|cur| {
                let cur_dir = cur.parent()?;
                let inst_dir = std::path::Path::new(&installed_exe).parent()?;
                Some(crate::globalpac_update::same_install_binaries(cur_dir, inst_dir))
            })
            .unwrap_or(false);
        crate::globalpac_update::decide_installed_launch(
            is_installed,
            is_cur_installed,
            globalpac_is_portatil(),
            same,
        )
    }
    #[cfg(not(windows))]
    {
        crate::globalpac_update::InstalledLaunchAction::ContinueNormal
    }
}

pub fn globalpac_launch_installed_exe() -> bool {
    #[cfg(windows)]
    {
        let (_, _, _, installed_exe) = crate::platform::get_install_info();
        match std::process::Command::new(&installed_exe).spawn() {
            Ok(_) => {
                hbb_common::log::info!(
                    "Globalpac: redirecionado para o executavel instalado ({})",
                    installed_exe
                );
                true
            }
            Err(err) => {
                hbb_common::log::warn!(
                    "Globalpac: falha ao abrir executavel instalado ({}): {}",
                    installed_exe,
                    err
                );
                false
            }
        }
    }
    #[cfg(not(windows))]
    {
        false
    }
}

pub fn globalpac_update_prefix() -> &'static str {
    if globalpac_is_suporte() {
        "Globalpac-Suporte"
    } else if globalpac_is_acesso() {
        crate::globalpac_update::ACESSO_UPDATE_PREFIX
    } else {
        "Globalpac"
    }
}

pub fn globalpac_check_update() -> ResultType<()> {
    let url = "https://api.github.com/repos/Globalpac/Globalpac-Remote/releases/latest";
    let client = crate::hbbs_http::create_http_client_with_url_strict(url)?;
    let response = client
        .get(url)
        .header("User-Agent", "Globalpac-Remote")
        .header("Accept", "application/vnd.github+json")
        .send()?;
    if !response.status().is_success() {
        bail!(
            "Falha ao consultar a release Globalpac: {}",
            response.status()
        );
    }
    let body: Value = response.json()?;
    let tag = body
        .get("tag_name")
        .and_then(|value| value.as_str())
        .unwrap_or_default()
        .trim_start_matches('v');
    if tag.is_empty() {
        bail!("Release Globalpac sem tag");
    }
    if get_version_number(tag) > get_version_number(crate::VERSION) {
        *SOFTWARE_UPDATE_URL.lock().unwrap() =
            format!("https://github.com/Globalpac/Globalpac-Remote/releases/tag/v{tag}");
    } else {
        *SOFTWARE_UPDATE_URL.lock().unwrap() = "".to_string();
    }
    Ok(())
}

pub fn globalpac_product_label() -> &'static str {
    crate::globalpac_update::product_label(globalpac_is_suporte(), globalpac_is_acesso())
}

// Nome da janela, do atalho e da notificacao. O APP_NAME tecnico nao muda.
pub fn globalpac_display_name() -> String {
    if globalpac_is_acesso() {
        crate::globalpac_update::ACESSO_DISPLAY_NAME.to_owned()
    } else {
        get_app_name()
    }
}

pub fn globalpac_visible_name_cmds(kind: &str) -> String {
    crate::globalpac_update::visible_name_cmds(globalpac_is_acesso(), kind)
}

#[cfg(windows)]
fn globalpac_console_session() -> Option<u32> {
    crate::platform::get_available_sessions(false)
        .into_iter()
        .map(|session| session.sid)
        .find(|sid| *sid != 0)
}

#[cfg(windows)]
fn globalpac_launch_notify(kind: &str, version: &str) {
    let version = version.trim();
    if !crate::globalpac_update::is_safe_version(version) {
        hbb_common::log::warn!("Globalpac: versao invalida no aviso de update");
        return;
    }
    let Some(sid) = globalpac_console_session() else {
        hbb_common::log::info!("Globalpac: sem sessao interativa para o aviso de update");
        return;
    };
    let Ok(exe) = std::env::current_exe() else {
        return;
    };
    let Some(exe) = exe.to_str() else {
        return;
    };
    let flag = if kind == crate::globalpac_update::KIND_UPDATED {
        "--globalpac-notify-updated"
    } else {
        "--globalpac-notify-available"
    };
    if let Err(err) = crate::platform::run_exe_in_session(exe, vec![flag, version], sid, false) {
        hbb_common::log::warn!("Globalpac: falha ao mostrar aviso de update: {err}");
    }
}

// Aviso e espera antes do update automatico. A checagem de sessao remota fica no updater.rs.
// Devolve false so se a versao for invalida.
pub fn globalpac_begin_auto_update(manually: bool, version: &str) -> bool {
    if !crate::globalpac_update::is_safe_version(version) {
        hbb_common::log::error!("Globalpac: recusei update com versao invalida");
        return false;
    }
    if manually {
        return true;
    }
    #[cfg(windows)]
    {
        hbb_common::log::info!("Globalpac: nova versao {version} disponivel, avisando antes de instalar");
        globalpac_launch_notify(crate::globalpac_update::KIND_AVAILABLE, version);
        let delay = crate::globalpac_update::parse_notice_delay_secs(
            std::env::var("GLOBALPAC_UPDATE_NOTICE_SECS").ok().as_deref(),
        );
        std::thread::sleep(std::time::Duration::from_secs(delay));
    }
    true
}

// Console da Globalpac (login da TI e address book compartilhado), pelo nginx em 443
// (/api -> 127.0.0.1:21114; a 21114 fica fechada pra fora). Para apontar pra outro endereco,
// troque so esta constante. A senha do preset do address book viaja nesse canal: nunca use http.
pub const GLOBALPAC_API_SERVER: &str = "https://rustdesk.globalpac.com.br";
pub const GLOBALPAC_AB_NAME: &str = "Globalpac Conecta";

pub fn globalpac_apply_server() {
    // Conta e address book so no cliente completo (Programa de TI). Suporte e Acesso ficam sem.
    let ti_client = !globalpac_is_suporte() && !globalpac_is_acesso();
    if !ti_client {
        let mut hard = config::HARD_SETTINGS.write().unwrap();
        hard.insert("disable-account".to_owned(), "Y".to_owned());
        hard.insert("disable-ab".to_owned(), "Y".to_owned());
    }
    // O Acesso precisa do api-server so para o heartbeat e o preset do address book (sem login).
    if ti_client || globalpac_is_acesso() {
        config::Config::set_option("api-server".to_owned(), GLOBALPAC_API_SERVER.to_owned());
    }
    config::LocalConfig::set_option("disable-group-panel".to_owned(), "Y".to_owned());
    config::Config::set_option("allow-auto-update".to_owned(), "Y".to_owned());
    config::Config::set_option(
        "custom-rendezvous-server".to_owned(),
        "rustdesk.globalpac.com.br".to_owned(),
    );
    config::Config::set_option(
        "relay-server".to_owned(),
        "rustdesk.globalpac.com.br".to_owned(),
    );
    config::Config::set_option(
        "key".to_owned(),
        "kwrVksGnr7O5FGpxqiPTGWKsi2mksEtI7B1DvoHfykc=".to_owned(),
    );
}

pub fn globalpac_apply_incoming() {
    std::env::set_var("GLOBALPAC_SUPPORT", "1");
    {
        let mut hard = config::HARD_SETTINGS.write().unwrap();
        hard.insert("conn-type".to_owned(), "incoming".to_owned());
        hard.insert("disable-settings".to_owned(), "Y".to_owned());
        hard.insert("disable-account".to_owned(), "Y".to_owned());
        hard.insert("disable-ab".to_owned(), "Y".to_owned());
        if globalpac_is_portatil() {
            hard.insert("disable-installation".to_owned(), "Y".to_owned());
        }
    }
    config::BUILTIN_SETTINGS
        .write()
        .unwrap()
        .insert("hide-help-cards".to_owned(), "Y".to_owned());
    config::Config::set_option(
        "verification-method".to_owned(),
        "use-temporary-password".to_owned(),
    );
    // Sem descoberta na rede local (#1): o servico responderia a qualquer ping UDP da LAN
    // com ID, hostname, MAC e usuario logado. A TI acha as maquinas pelo address book.
    globalpac_disable_lan_discovery();
}

fn globalpac_disable_lan_discovery() {
    config::OVERWRITE_SETTINGS
        .write()
        .unwrap()
        .insert("enable-lan-discovery".to_owned(), "N".to_owned());
}

// Senha de admin do Acesso (#17). Nenhuma senha vai para log ou saida.
pub static GLOBALPAC_ADMIN_DENIED: std::sync::atomic::AtomicBool =
    std::sync::atomic::AtomicBool::new(false);

// --admin-password VALOR ou a variavel GLOBALPAC_ADMIN_PASSWORD (preferida: nao fica na linha de comando).
fn globalpac_admin_password_input(args: &[String]) -> Option<String> {
    crate::globalpac_auth::admin_password_from_args(args).or_else(|| {
        std::env::var("GLOBALPAC_ADMIN_PASSWORD")
            .ok()
            .filter(|value| !value.is_empty())
    })
}

fn globalpac_check_admin(password: Option<String>, context: &str) -> bool {
    if let Err(err) =
        crate::globalpac_auth::check_hash(crate::globalpac_auth::INSTALL_PASSWORD_HASH)
    {
        hbb_common::log::error!(
            "Globalpac Acesso: build sem hash valido da senha de admin ({err:?}); {context} recusado"
        );
        return false;
    }
    let ok = password
        .as_deref()
        .map(crate::globalpac_auth::verify_admin_password)
        .unwrap_or(false);
    if !ok {
        hbb_common::log::warn!(
            "Globalpac Acesso: senha de admin ausente ou incorreta; {context} recusado"
        );
    }
    ok
}

// Inicio do install_me: vale para o --silent-install e para a tela de instalacao.
// Tira o marcador da senha das opcoes e, no Acesso, recusa se a senha de admin nao conferir.
pub fn globalpac_acesso_install_gate(options: &str) -> ResultType<String> {
    let (rest, from_options) = crate::globalpac_auth::take_options_token(options);
    if !globalpac_requires_admin_password() {
        return Ok(rest);
    }
    let args: Vec<String> = std::env::args().collect();
    let password = from_options.or_else(|| globalpac_admin_password_input(&args));
    if !globalpac_check_admin(password, "instalacao") {
        GLOBALPAC_ADMIN_DENIED.store(true, std::sync::atomic::Ordering::SeqCst);
        bail!("Senha de administrador incorreta. Instalacao recusada.");
    }
    Ok(rest)
}

// A tela de instalacao confere a senha antes de chamar o install_me.
pub fn globalpac_main_get_common(key: &str) -> Option<String> {
    let hex = key.strip_prefix(crate::globalpac_auth::CHECK_KEY)?;
    let password = crate::globalpac_auth::hex_decode(hex);
    Some((globalpac_requires_admin_password() && globalpac_check_admin(password, "conferencia na tela")).to_string())
}

fn globalpac_set_permanent_password_authorized(admin: &str, password: &str) -> ResultType<()> {
    let value = crate::globalpac_auth::wrap_ipc_password(admin, password);
    if crate::ipc::set_permanent_password_with_ack(value)? {
        Ok(())
    } else {
        bail!("o servico recusou a troca da senha")
    }
}

// No servidor (IPC): uma troca da senha permanente pode vir com a senha de admin.
// None = recusar. Some((senha, autorizado)).
pub fn globalpac_unwrap_permanent_password(value: String) -> Option<(String, bool)> {
    use crate::globalpac_auth::IpcPassword;
    match crate::globalpac_auth::unwrap_ipc_password(&value) {
        IpcPassword::Plain(value) => Some((value, false)),
        IpcPassword::WithAdmin {
            admin,
            new_password,
        } => {
            if globalpac_is_acesso()
                && globalpac_check_admin(Some(admin), "troca da senha de conexao")
            {
                Some((new_password, true))
            } else {
                None
            }
        }
        IpcPassword::Malformed => None,
    }
}

// Depois do --silent-install do Acesso. A senha de admin ja foi conferida no install_me.
// Saida: 0 ok, 1 falha na instalacao, 3 senha de admin incorreta, 4 falha ao gravar a senha da TI.
pub fn globalpac_acesso_after_silent_install(args: &[String], res: &ResultType<()>) {
    if !globalpac_requires_admin_password() {
        return;
    }
    if let Err(err) = res {
        println!("Falha na instalacao: {err}");
        let denied = GLOBALPAC_ADMIN_DENIED.load(std::sync::atomic::Ordering::SeqCst);
        std::process::exit(if denied { 3 } else { 1 });
    }
    // Cliente completo (TI): so a saida em caso de falha; nada de senha de conexao.
    if !globalpac_is_acesso() {
        return;
    }
    if let Some(password) = crate::globalpac_auth::password_from_args(args) {
        let admin = globalpac_admin_password_input(args).unwrap_or_default();
        match globalpac_set_permanent_password_authorized(&admin, &password) {
            Ok(()) => println!("Instalacao concluida. Senha de conexao definida pela TI."),
            Err(err) => {
                println!("Instalacao concluida, mas falhou ao gravar a senha de conexao: {err}");
                std::process::exit(4);
            }
        }
    } else {
        println!("Instalacao concluida. O servico gera uma senha de conexao aleatoria para esta maquina (nao exibida).");
    }
}

// --password no Acesso: so com a senha de admin. Saida: 0 ok, 1 uso, 3 senha de admin incorreta, 4 falha.
#[cfg(not(any(target_os = "android", target_os = "ios")))]
pub fn globalpac_acesso_cli_password(args: &[String]) {
    #[cfg(windows)]
    let elevated =
        crate::platform::is_elevated(None).unwrap_or_default() || crate::platform::is_root();
    #[cfg(not(windows))]
    let elevated = crate::platform::is_root();
    if !crate::platform::is_installed() || !elevated {
        println!("Instalacao e privilegios de administrador sao necessarios.");
        std::process::exit(1);
    }
    let Some(password) = args
        .get(1)
        .filter(|value| !value.is_empty() && !value.starts_with('-'))
        .cloned()
    else {
        println!("Uso: RustDesk-Globalpac-Acesso.exe --password NOVA-SENHA (senha de admin em GLOBALPAC_ADMIN_PASSWORD ou --admin-password)");
        std::process::exit(1);
    };
    let admin = globalpac_admin_password_input(args);
    if !globalpac_check_admin(admin.clone(), "troca da senha de conexao") {
        println!("Senha de administrador incorreta. Troca recusada.");
        std::process::exit(3);
    }
    match globalpac_set_permanent_password_authorized(&admin.unwrap_or_default(), &password) {
        Ok(()) => println!("Senha de conexao trocada."),
        Err(err) => {
            println!("Falha ao trocar a senha de conexao: {err}");
            std::process::exit(4);
        }
    }
}

// Address book compartilhado (#19): o servico envia os preset-address-book-* no sysinfo
// (hbbs_http/sync.rs), sem conta logada, e o Console poe a maquina no address book com a senha.
// A senha permanente fica so em hash, entao o texto puro so passa por aqui: ao gerar a senha
// aleatoria e ao trocar a senha com a senha de admin. O valor nunca vai para log ou saida.
pub fn globalpac_acesso_apply_ab_preset(password: &str) {
    if !globalpac_is_acesso() || password.is_empty() {
        return;
    }
    config::Config::set_option(
        "preset-address-book-name".to_owned(),
        GLOBALPAC_AB_NAME.to_owned(),
    );
    config::Config::set_option("preset-address-book-alias".to_owned(), whoami_hostname());
    config::Config::set_option("preset-address-book-password".to_owned(), password.to_owned());
    hbb_common::log::info!("Globalpac Acesso: preset do address book gravado (senha omitida)");
}

// No --server do Acesso: se a maquina ainda nao tem senha permanente, gera uma aleatoria e unica.
pub fn globalpac_acesso_ensure_connection_password() {
    if !globalpac_is_acesso() || config::Config::has_permanent_password() {
        return;
    }
    let password = crate::globalpac_auth::generate_connection_password(|buf| {
        use hbb_common::rand::RngCore;
        hbb_common::rand::rngs::OsRng.fill_bytes(buf)
    });
    if config::Config::set_permanent_password(&password) {
        hbb_common::log::info!("Globalpac Acesso: senha de conexao aleatoria gerada para esta maquina");
        globalpac_acesso_apply_ab_preset(&password);
    } else {
        hbb_common::log::error!("Globalpac Acesso: falha ao gravar a senha de conexao aleatoria");
    }
}

// --- #18: desinstalar e parar o servico so com a senha de admin ---

// Pede a senha num console, sem eco, quando ela nao veio por argumento ou variavel.
#[cfg(windows)]
fn globalpac_prompt_admin_password() -> Option<String> {
    use std::io::Write;
    use std::os::windows::io::AsRawHandle;
    #[link(name = "kernel32")]
    extern "system" {
        fn AllocConsole() -> i32;
        fn GetConsoleMode(handle: *mut std::ffi::c_void, mode: *mut u32) -> i32;
        fn SetConsoleMode(handle: *mut std::ffi::c_void, mode: u32) -> i32;
        fn ReadConsoleW(
            handle: *mut std::ffi::c_void,
            buffer: *mut u16,
            to_read: u32,
            read: *mut u32,
            control: *mut std::ffi::c_void,
        ) -> i32;
    }
    unsafe {
        AllocConsole();
    }
    let conin = std::fs::OpenOptions::new()
        .read(true)
        .write(true)
        .open("CONIN$")
        .ok()?;
    let mut conout = std::fs::OpenOptions::new().write(true).open("CONOUT$").ok();
    if let Some(out) = conout.as_mut() {
        let _ = write!(out, "Senha de administrador Globalpac para desinstalar: ");
        let _ = out.flush();
    }
    let handle = conin.as_raw_handle() as *mut std::ffi::c_void;
    let mut buffer = vec![0u16; 1024];
    let mut read = 0u32;
    let ok = unsafe {
        let mut mode = 0u32;
        let has_mode = GetConsoleMode(handle, &mut mode) != 0;
        if has_mode {
            // Sem eco (ENABLE_ECHO_INPUT = 0x0004).
            SetConsoleMode(handle, mode & !0x0004);
        }
        let result = ReadConsoleW(
            handle,
            buffer.as_mut_ptr(),
            buffer.len() as u32,
            &mut read,
            std::ptr::null_mut(),
        );
        if has_mode {
            SetConsoleMode(handle, mode);
        }
        result != 0
    };
    if let Some(out) = conout.as_mut() {
        let _ = writeln!(out);
    }
    let read = (read as usize).min(buffer.len());
    let value = String::from_utf16_lossy(&buffer[..read])
        .trim_end_matches(&['\r', '\n'][..])
        .to_owned();
    buffer.iter_mut().for_each(|c| *c = 0);
    if ok && !value.is_empty() {
        Some(value)
    } else {
        None
    }
}

// --uninstall (atalho, "Desinstalar" do Windows e linha de comando) no Acesso.
#[cfg(windows)]
pub fn globalpac_acesso_uninstall_allowed(args: &[String]) -> bool {
    if !globalpac_requires_admin_password() {
        return true;
    }
    let password = globalpac_admin_password_input(args).or_else(globalpac_prompt_admin_password);
    if globalpac_check_admin(password, "desinstalacao") {
        return true;
    }
    println!("Senha de administrador incorreta. Desinstalacao recusada.");
    crate::platform::windows::message_box("Senha de administrador incorreta. Desinstalação recusada.");
    false
}

// "Parar servico" pela tela ou bandeja fica bloqueado no Acesso.
pub fn globalpac_acesso_blocks_stop_service(key: &str, value: &str) -> bool {
    if key == "stop-service" && value == "Y" && globalpac_is_acesso() {
        hbb_common::log::warn!("Globalpac Acesso: parar o servico pela tela esta bloqueado");
        return true;
    }
    false
}

// No servidor (IPC): o Acesso ignora pedidos de stop-service vindos de outros processos.
pub fn globalpac_filter_options(
    mut options: std::collections::HashMap<String, String>,
) -> std::collections::HashMap<String, String> {
    if globalpac_is_acesso() {
        let current = config::Config::get_option("stop-service");
        if options.get("stop-service").map(|v| v.as_str()) == Some("Y") && current != "Y" {
            hbb_common::log::warn!("Globalpac Acesso: stop-service via IPC ignorado");
            options.insert("stop-service".to_owned(), current);
        }
    }
    options
}

// Deixa explicita a DACL do servico: so SYSTEM e Administradores param, mudam ou apagam.
// Usuarios comuns e interativos so consultam o estado.
#[cfg(windows)]
pub fn globalpac_acesso_harden_service() {
    use std::os::windows::process::CommandExt;
    if !globalpac_is_acesso() {
        return;
    }
    let name = crate::get_app_name();
    let sddl = "D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCLCSWLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)(A;;CCLCSWLOCRRC;;;AU)";
    match std::process::Command::new("sc.exe")
        .args(["sdset", name.as_str(), sddl])
        .creation_flags(0x0800_0000)
        .output()
    {
        Ok(out) if out.status.success() => {
            hbb_common::log::info!("Globalpac Acesso: DACL do servico aplicada")
        }
        Ok(out) => hbb_common::log::warn!(
            "Globalpac Acesso: sc sdset falhou ({:?})",
            out.status.code()
        ),
        Err(err) => hbb_common::log::warn!("Globalpac Acesso: sc sdset nao rodou: {err}"),
    }
}

pub fn globalpac_apply_acesso() {
    std::env::set_var("GLOBALPAC_ACESSO", "1");
    // Saida livre (#24): o travamento de so receber conexao fica no Suporte.
    // O painel da direita aceita ID e senha temporaria. A senha permanente
    // fica oculta porque use-permanent-password faz a tela mostrar "-".
    // disable-settings e disable-change-permanent-password continuam ligados.
    {
        let mut hard = config::HARD_SETTINGS.write().unwrap();
        hard.insert("approve-mode".to_owned(), "password".to_owned());
        hard.insert(
            "verification-method".to_owned(),
            "use-permanent-password".to_owned(),
        );
    }
    // A senha permanente so muda pelo fluxo com a senha de admin (#17).
    config::BUILTIN_SETTINGS.write().unwrap().insert(
        "disable-change-permanent-password".to_owned(),
        "Y".to_owned(),
    );
    // #18: sem tela de configuracoes e sem "Parar servico" na tela e na bandeja.
    config::HARD_SETTINGS
        .write()
        .unwrap()
        .insert("disable-settings".to_owned(), "Y".to_owned());
    config::BUILTIN_SETTINGS
        .write()
        .unwrap()
        .insert("hide-stop-service".to_owned(), "Y".to_owned());
    config::Config::set_option("approve-mode".to_owned(), "password".to_owned());
    config::Config::set_option(
        "verification-method".to_owned(),
        "use-permanent-password".to_owned(),
    );
    globalpac_disable_lan_discovery();
}

pub fn globalpac_verified_update_artifact(
    update_url: &str,
    query: &crate::update_metadata::UpdateArtifactQuery<'_>,
) -> ResultType<crate::update_metadata::VerifiedUpdateArtifact> {
    let version = update_url
        .split('/')
        .last()
        .unwrap_or_default()
        .trim_start_matches('v');
    if version.is_empty() {
        bail!("Release Globalpac sem versão");
    }
    let filename = format!(
        "{}-{}-{}.{}",
        globalpac_update_prefix(),
        version,
        query.arch,
        query.format
    );
    let url = format!(
        "https://github.com/Globalpac/Globalpac-Remote/releases/download/v{version}/{filename}"
    );
    let api = format!(
        "https://api.github.com/repos/Globalpac/Globalpac-Remote/releases/tags/v{version}"
    );
    let client = crate::hbbs_http::create_http_client_with_url_strict(&api)?;
    let response = client
        .get(&api)
        .header("User-Agent", "Globalpac-Remote")
        .header("Accept", "application/vnd.github+json")
        .send()?;
    if !response.status().is_success() {
        bail!(
            "Falha ao consultar a release Globalpac: {}",
            response.status()
        );
    }
    let body: Value = response.json()?;
    let asset = body
        .get("assets")
        .and_then(|value| value.as_array())
        .into_iter()
        .flatten()
        .find(|asset| {
            asset
                .get("name")
                .and_then(|value| value.as_str())
                == Some(filename.as_str())
        });
    let Some(asset) = asset else {
        bail!("Asset Globalpac não encontrado: {filename}");
    };
    let size = asset.get("size").and_then(|value| value.as_u64()).unwrap_or(0);
    if size == 0 {
        bail!("Asset Globalpac sem tamanho: {filename}");
    }
    let digest = asset
        .get("digest")
        .and_then(|value| value.as_str())
        .unwrap_or_default();
    let sha256 = digest
        .strip_prefix("sha256:")
        .unwrap_or("")
        .to_string();
    if sha256.len() != 64 || !sha256.bytes().all(|byte| byte.is_ascii_hexdigit()) {
        bail!("Asset Globalpac sem sha256 válido: {filename}");
    }
    Ok(crate::update_metadata::VerifiedUpdateArtifact {
        version: version.to_string(),
        url,
        size,
        sha256,
    })
}

'@
$marker = $marker.Replace("`r`n", "`n")
Replace-Once -Path $common -Old "fn read_custom_client_advanced_settings(" -New ($marker + "fn read_custom_client_advanced_settings(")
Replace-Once -Path (Join-Root "src\core_main.rs") -Old "_is_quick_support |= !crate::platform::is_installed()" -New "let globalpac_incoming = _is_quick_support || crate::common::globalpac_support_marker_exists();`r`n        if globalpac_incoming {`r`n            _is_quick_support = true;`r`n        }`r`n        crate::common::globalpac_apply_server();`r`n        _is_quick_support |= !crate::platform::is_installed()"
Replace-Once -Path (Join-Root "src\core_main.rs") -Old "crate::portable_service::client::set_quick_support(_is_quick_support);" -New "crate::portable_service::client::set_quick_support(_is_quick_support);`r`n        if globalpac_incoming {`r`n            crate::common::globalpac_apply_incoming();`r`n        }`r`n        if crate::common::globalpac_is_acesso() {`r`n            crate::common::globalpac_apply_acesso();`r`n        }"

# Desde a 1.5.4 ha outra chamada num bloco Linux+drm (o build Linux nao liga drm); a ancora e a chamada comum.
Replace-Regex-Once -Path (Join-Root "src\core_main.rs") -Pattern '(#\[cfg\(not\(all\(target_os = "linux", feature = "drm"\)\)\)\]\r?\n    crate::load_custom_client\(\);)' -Replacement ("crate::common::globalpac_apply_app_name();`n    " + '$1')
Replace-Once -Path (Join-Root "src\core_main.rs") -Old "let click_setup = cfg!(windows) && args.is_empty() && crate::common::is_setup(&arg_exe);" -New "let mut globalpac_open_installer = false;`n    if cfg!(windows) && args.is_empty() {`n        match crate::common::globalpac_installed_launch_action() {`n            crate::globalpac_update::InstalledLaunchAction::ContinueNormal => {}`n            crate::globalpac_update::InstalledLaunchAction::LaunchInstalled => {`n                if crate::common::globalpac_launch_installed_exe() {`n                    return None;`n                }`n            }`n            crate::globalpac_update::InstalledLaunchAction::OpenInstaller => {`n                globalpac_open_installer = true;`n            }`n        }`n    }`n    let click_setup = cfg!(windows)`n        && args.is_empty()`n        && (crate::common::is_setup(&arg_exe) || globalpac_open_installer || crate::common::globalpac_suporte_click_setup() || crate::common::globalpac_acesso_click_setup());"

$windows = Join-Root "src\platform\windows.rs"
$copyPrep = @'
let main_exe = copy_raw_cmd(src_exe, exe, path)?;
    let rename_exe = rename_exe_cmd(src_exe, path)?;
    let support_marker = if std::env::var("GLOBALPAC_SUPPORT").ok().as_deref() == Some("1") {
        format!("echo globalpac>\"{path}\\globalpac-suporte.txt\"")
    } else if std::env::var("GLOBALPAC_ACESSO").ok().as_deref() == Some("1") {
        format!("echo globalpac>\"{path}\\globalpac-acesso.txt\"")
    } else {
        String::new()
    };
'@
Replace-Once -Path $windows -Old 'let main_exe = copy_raw_cmd(src_exe, exe, path)?;' -New ($copyPrep.Replace("`r`n", "`n").TrimEnd())
$copyLine = @'
copy /Y \"{ORIGIN_PROCESS_EXE}\" \"{path}\\{broker_exe}\"
        {rename_exe}
        {support_marker}
'@
Replace-Once -Path $windows -Old 'copy /Y \"{ORIGIN_PROCESS_EXE}\" \"{path}\\{broker_exe}\"' -New ($copyLine.Replace("`r`n", "`n").TrimEnd())
Replace-Once -Path $windows -Old 'broker_exe = win_topmost_window::INJECTED_PROCESS_EXE,' -New "broker_exe = win_topmost_window::INJECTED_PROCESS_EXE,`n        rename_exe = rename_exe,`n        support_marker = support_marker,"

Replace-Once -Path (Join-Root "src\core_main.rs") -Old 'let res = platform::install_me(options, "".to_owned(), true, debug);' -New ('let res = platform::install_me(options, "".to_owned(), true, debug);' + "`r`n                crate::common::globalpac_acesso_after_silent_install(&args, &res);")

if ([string]::IsNullOrWhiteSpace($env:VERSION)) {
    throw "A variavel VERSION nao esta definida"
}
# A versão da base vem do RUSTDESK_REF do workflow, para subir a base sem editar este script.
$baseVersion = $env:RUSTDESK_REF
if ([string]::IsNullOrWhiteSpace($baseVersion)) {
    throw "A variavel RUSTDESK_REF nao esta definida"
}
Replace-Once -Path (Join-Root "Cargo.toml") -Old "version = `"$baseVersion`"" -New "version = `"$($env:VERSION)`""
$lockPath = Join-Root "Cargo.lock"
$lockText = [System.IO.File]::ReadAllText($lockPath)
$lockPattern = '(?m)^name = "rustdesk"\r?\nversion = "' + [regex]::Escape($baseVersion) + '"'
$lockCount = ([regex]::Matches($lockText, $lockPattern)).Count
if ($lockCount -ne 1) {
    throw "Esperava 1 pacote rustdesk $baseVersion no Cargo.lock, achei ${lockCount}"
}
$lockNewline = if ($lockText.Contains("`r`n")) { "`r`n" } else { "`n" }
$lockUpdated = [regex]::Replace(
    $lockText,
    $lockPattern,
    ("name = `"rustdesk`"{0}version = `"{1}`"" -f $lockNewline, $env:VERSION),
    1
)
$utf8 = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($lockPath, $lockUpdated, $utf8)

$updater = Join-Root "src\updater.rs"
Replace-Once -Path $updater -Old 'do_check_software_update()?;' -New 'crate::common::globalpac_check_update()?;'
Replace-Once -Path $updater -Old @'
let artifact = verified_update_artifact_from_release_page_url(&update_url, &query)?;
        let download_url = artifact.url.as_str();
'@ -New (@'
let artifact = crate::common::globalpac_verified_update_artifact(&update_url, &query)?;
        let download_url = artifact.url.as_str();
'@.Replace("`r`n", "`n").TrimEnd())

$artifactRs = Join-Root "src\updater\artifact.rs"
Replace-Once -Path $artifactRs -Old 'if owner != "rustdesk"' -New 'if !((owner == "rustdesk" && repo == "rustdesk") || (owner == "Globalpac" && repo == "Globalpac-Remote"))'
Replace-Once -Path $artifactRs -Old '|| repo != "rustdesk"' -New '|| false'

$flutterCommon = Join-Root "flutter\lib\common.dart"
Replace-Once -Path $flutterCommon -Old "launchUrl(Uri.parse('https://rustdesk.com'));" -New "launchUrl(Uri.parse('https://globalpac.com.br'));"
$loginDialog = Join-Root "flutter\lib\common\widgets\login.dart"
Replace-Once -Path $loginDialog -Old "Future<bool?> loginDialog() {" -New "Future<bool?> loginDialog() { return Future.value(null); }`n`nFuture<bool?> loginDialogUnusedGlobalpac() {"
Replace-Once -Path $flutterCommon -Old 'translate("powered_by_me"),' -New '"Desenvolvido por Globalpac",'

# --- Previa da tela antes de conectar (#20) ---
# A logica pura (pedido, situacao, tamanho, JPEG, URL) fica em brand/rust/src/globalpac_preview.rs.
# Aqui ficam so a captura GDI e o envio. Quem roda isto e o processo --server, que o
# servico SYSTEM ja abre na sessao do usuario; por isso nao precisa de outro helper.
$previewGlue = @'
// Previa da tela (#20). So o Conecta responde. Uma captura por pedido, nada em disco.
pub fn globalpac_preview_handle(request: Value, heartbeat_url: String) {
    use std::sync::atomic::Ordering;
    if !globalpac_is_acesso() {
        return;
    }
    let Some(pedido) = crate::globalpac_preview::Request::parse(
        request.get("nonce").and_then(|v| v.as_str()),
        request.get("largura").and_then(|v| v.as_u64()),
        request.get("qualidade").and_then(|v| v.as_u64()),
    ) else {
        hbb_common::log::warn!("Globalpac: pedido de previa invalido");
        return;
    };
    let Some(url) = crate::globalpac_preview::response_url(&heartbeat_url) else {
        hbb_common::log::warn!("Globalpac: previa sem URL segura de resposta");
        return;
    };
    if crate::globalpac_preview::BUSY.swap(true, Ordering::SeqCst) {
        return;
    }
    std::thread::spawn(move || {
        let body = globalpac_preview_body(&pedido);
        if let Err(err) = post_request_sync(url, body, "") {
            hbb_common::log::warn!("Globalpac: previa nao enviada: {err}");
        } else {
            hbb_common::log::info!("Globalpac: previa enviada ao Console");
        }
        crate::globalpac_preview::BUSY.store(false, Ordering::SeqCst);
    });
}

fn globalpac_preview_body(pedido: &crate::globalpac_preview::Request) -> String {
    let (locked, prelogin, idle) = globalpac_preview_state();
    let situacao = crate::globalpac_preview::situacao(locked, prelogin, idle);
    let mut v = json!({
        "id": Config::get_id(),
        "uuid": encode64(hbb_common::get_uuid()),
        "nonce": pedido.nonce,
        "situacao": situacao.as_str(),
    });
    if let Some(idle) = idle {
        v["ocioso_s"] = json!(idle);
    }
    if situacao.captura() {
        match globalpac_preview_jpeg(pedido.width, pedido.quality) {
            Ok(jpeg) => v["jpeg"] = json!(hbb_common::base64::encode(&jpeg)),
            Err(err) => v["erro"] = json!(err),
        }
    }
    v.to_string()
}

#[cfg(windows)]
fn globalpac_preview_state() -> (bool, bool, Option<u64>) {
    use winapi::um::winuser::{GetLastInputInfo, LASTINPUTINFO};
    let locked = crate::platform::is_locked();
    let prelogin = crate::platform::is_prelogin();
    let mut info = LASTINPUTINFO {
        cbSize: std::mem::size_of::<LASTINPUTINFO>() as u32,
        dwTime: 0,
    };
    let idle = unsafe {
        if GetLastInputInfo(&mut info) != 0 {
            let now = winapi::um::sysinfoapi::GetTickCount();
            Some((now.wrapping_sub(info.dwTime) / 1000) as u64)
        } else {
            None
        }
    };
    (locked, prelogin, idle)
}

#[cfg(not(windows))]
fn globalpac_preview_state() -> (bool, bool, Option<u64>) {
    (false, false, None)
}

// Tela principal reduzida direto pelo GDI (StretchBlt HALFTONE), sem passar pelo
// servico de video: nao abre sessao, nao mexe no DXGI de uma conexao aberta.
#[cfg(windows)]
fn globalpac_preview_jpeg(width: u32, quality: u8) -> Result<Vec<u8>, String> {
    use std::ptr::null_mut;
    use winapi::um::wingdi::{
        CreateCompatibleBitmap, CreateCompatibleDC, DeleteDC, DeleteObject, GetDIBits,
        SelectObject, SetBrushOrgEx, SetStretchBltMode, StretchBlt, BITMAPINFO,
        BITMAPINFOHEADER, BI_RGB, CAPTUREBLT, DIB_RGB_COLORS, HALFTONE, SRCCOPY,
    };
    use winapi::um::winuser::{GetDC, GetSystemMetrics, ReleaseDC, SM_CXSCREEN, SM_CYSCREEN};
    crate::platform::try_change_desktop();
    unsafe {
        let sw = GetSystemMetrics(SM_CXSCREEN);
        let sh = GetSystemMetrics(SM_CYSCREEN);
        if sw <= 0 || sh <= 0 {
            return Err("tela sem tamanho".to_owned());
        }
        let (w, h) = crate::globalpac_preview::scaled_size(sw as u32, sh as u32, width);
        let screen = GetDC(null_mut());
        if screen.is_null() {
            return Err("sem acesso a tela".to_owned());
        }
        let mem = CreateCompatibleDC(screen);
        let bmp = if mem.is_null() {
            null_mut()
        } else {
            CreateCompatibleBitmap(screen, w as i32, h as i32)
        };
        let mut out = Err("falha na captura".to_owned());
        if !bmp.is_null() {
            let old = SelectObject(mem, bmp as _);
            SetStretchBltMode(mem, HALFTONE);
            SetBrushOrgEx(mem, 0, 0, null_mut());
            let copied = StretchBlt(
                mem, 0, 0, w as i32, h as i32, screen, 0, 0, sw, sh, SRCCOPY | CAPTUREBLT,
            );
            // GetDIBits exige o bitmap fora do DC.
            SelectObject(mem, old);
            if copied != 0 {
                let mut bmi: BITMAPINFO = std::mem::zeroed();
                bmi.bmiHeader.biSize = std::mem::size_of::<BITMAPINFOHEADER>() as u32;
                bmi.bmiHeader.biWidth = w as i32;
                bmi.bmiHeader.biHeight = -(h as i32);
                bmi.bmiHeader.biPlanes = 1;
                bmi.bmiHeader.biBitCount = 32;
                bmi.bmiHeader.biCompression = BI_RGB;
                let mut bgra = vec![0u8; (w as usize) * (h as usize) * 4];
                let lines = GetDIBits(
                    mem,
                    bmp,
                    0,
                    h,
                    bgra.as_mut_ptr() as _,
                    &mut bmi,
                    DIB_RGB_COLORS,
                );
                if lines == h as i32 {
                    if let Some(mut rgb) = crate::globalpac_preview::bgra_to_rgb(&bgra, w, h) {
                        out = crate::globalpac_preview::encode_jpeg(&rgb, w, h, quality);
                        rgb.fill(0);
                    }
                }
                bgra.fill(0);
            }
            DeleteObject(bmp as _);
        }
        if !mem.is_null() {
            DeleteDC(mem);
        }
        ReleaseDC(null_mut(), screen);
        out
    }
}

#[cfg(not(windows))]
fn globalpac_preview_jpeg(_width: u32, _quality: u8) -> Result<Vec<u8>, String> {
    Err("previa so no Windows".to_owned())
}

'@
Replace-Once -Path $common -Old "fn read_custom_client_advanced_settings(" -New ($previewGlue.Replace("`r`n", "`n") + "fn read_custom_client_advanced_settings(")
Replace-Once -Path (Join-Root "src\hbbs_http\sync.rs") -Old 'if rsp.remove("sysinfo").is_some() {' -New ("if let Some(previa) = rsp.remove(crate::globalpac_preview::HEARTBEAT_FIELD) {`n                            crate::common::globalpac_preview_handle(previa, url.clone());`n                        }`n                        " + 'if rsp.remove("sysinfo").is_some() {')
# Desde a 1.5.4 o heartbeat move a url para o post_request; a previa acima ainda usa a url depois.
Replace-Once -Path (Join-Root "src\hbbs_http\sync.rs") -Old 'crate::post_request(url, v.to_string(), "").await;' -New 'crate::post_request(url.clone(), v.to_string(), "").await;'
# Address book (#19): a 1.5.4 tirou a senha do preset do sysinfo (rustdesk#17130). O Console
# Globalpac e sempre HTTPS (GLOBALPAC_API_SERVER) e precisa dela para a TI conectar pela agenda.
Replace-Regex-Once -Path (Join-Root "src\hbbs_http\sync.rs") -Pattern '(v\[keys::OPTION_PRESET_ADDRESS_BOOK_ALIAS\] = json!\(ab_alias\);\r?\n                    \})' -Replacement ('$1' + "`n                    let ab_password = Config::get_option(keys::OPTION_PRESET_ADDRESS_BOOK_PASSWORD);`n                    if !ab_password.is_empty() {`n                        v[keys::OPTION_PRESET_ADDRESS_BOOK_PASSWORD] = json!(ab_password);`n                    }")

# --- Senha de admin do Acesso (#17) ---
# A logica pura fica em brand/rust/src/globalpac_auth.rs (testada com cargo test no CI).
$authDst = Join-Root "src\globalpac_auth.rs"
Copy-Item (Join-Path $brand "rust\src\globalpac_auth.rs") $authDst -Force
Copy-Item (Join-Path $brand "rust\src\globalpac_update.rs") (Join-Root "src\globalpac_update.rs") -Force
Copy-Item (Join-Path $brand "rust\src\globalpac_preview.rs") (Join-Root "src\globalpac_preview.rs") -Force
Replace-Once -Path (Join-Root "src\lib.rs") -Old "pub mod common;" -New "pub mod common;`npub mod globalpac_auth;`npub mod globalpac_preview;`npub mod globalpac_update;"
Replace-Once -Path (Join-Root "Cargo.toml") -Old 'sha2 = "0.10"' -New ('sha2 = "0.10"' + "`n" + 'argon2 = { version = "=0.5.3", default-features = false, features = ["alloc", "password-hash"] }')

# O build usa cargo --locked: acrescenta o argon2 ao Cargo.lock sem re-resolver as outras dependencias.
# base64ct, cpufeatures, digest, rand_core 0.6.4 e subtle ja estao no Cargo.lock do RustDesk 1.5.4 e 1.5.5.
# Se subir o RUSTDESK_REF, o workflow "Testes da marca" confere com cargo metadata --locked.
$argonLockPackages = [ordered]@{
    "argon2" = @'
[[package]]
name = "argon2"
version = "0.5.3"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "3c3610892ee6e0cbce8ae2700349fcf8f98adb0dbfbee85aec3c9179d29cc072"
dependencies = [
 "base64ct",
 "blake2",
 "cpufeatures",
 "password-hash",
]
'@
    "blake2" = @'
[[package]]
name = "blake2"
version = "0.10.6"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "46502ad458c9a52b69d4d4d32775c788b7a1b85e8bc9d482d92250fc0e3f8efe"
dependencies = [
 "digest",
]
'@
    "password-hash" = @'
[[package]]
name = "password-hash"
version = "0.5.0"
source = "registry+https://github.com/rust-lang/crates.io-index"
checksum = "346f04948ba92c43e8469c1ee6736c7563d71012b17d40745260fe106aac2166"
dependencies = [
 "base64ct",
 "rand_core 0.6.4",
 "subtle",
]
'@
}
$argonLockPath = Join-Root "Cargo.lock"
$argonLockRaw = [System.IO.File]::ReadAllText($argonLockPath)
$argonLockNewline = if ($argonLockRaw.Contains("`r`n")) { "`r`n" } else { "`n" }
$argonLock = $argonLockRaw.Replace("`r`n", "`n")
foreach ($dep in @("base64ct", "cpufeatures", "digest", "subtle")) {
    if (([regex]::Matches($argonLock, "(?m)^name = `"$([regex]::Escape($dep))`"$")).Count -ne 1) {
        throw "Esperava 1 pacote $dep no Cargo.lock para o argon2"
    }
}
if (-not $argonLock.Contains("`nname = `"rand_core`"`nversion = `"0.6.4`"`n")) {
    throw "Esperava rand_core 0.6.4 no Cargo.lock para o argon2"
}
foreach ($name in $argonLockPackages.Keys) {
    if ($argonLock.Contains("`nname = `"$name`"`n")) {
        throw "O Cargo.lock ja tem o pacote $name"
    }
    $block = $argonLockPackages[$name].Replace("`r`n", "`n").TrimEnd() + "`n`n"
    $next = [regex]::Matches($argonLock, '(?m)^\[\[package\]\]\nname = "([^"]+)"') |
        Where-Object { [string]::CompareOrdinal($_.Groups[1].Value, $name) -gt 0 } |
        Select-Object -First 1
    if ($null -eq $next) {
        throw "Sem ponto de insercao para $name no Cargo.lock"
    }
    $argonLock = $argonLock.Insert($next.Index, $block)
}
$rustdeskDeps = [regex]::Match($argonLock, '(?s)\[\[package\]\]\nname = "rustdesk"\nversion = "[^"]+"\ndependencies = \[\n(.*?)\]')
if (-not $rustdeskDeps.Success) {
    throw "Pacote rustdesk sem dependencias no Cargo.lock"
}
$depStart = $rustdeskDeps.Groups[1].Index
$depAfter = [regex]::Matches($rustdeskDeps.Groups[1].Value, '(?m)^ "([^" ]+)[^"]*",$') |
    Where-Object { [string]::CompareOrdinal($_.Groups[1].Value, "argon2") -gt 0 } |
    Select-Object -First 1
if ($null -eq $depAfter) {
    throw "Sem ponto de insercao do argon2 nas dependencias do rustdesk"
}
$argonLock = $argonLock.Insert($depStart + $depAfter.Index, " `"argon2`",`n")
$utf8 = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($argonLockPath, $argonLock.Replace("`n", $argonLockNewline), $utf8)

# So o hash Argon2id entra no build, vindo do secret. A senha em texto nunca passa por aqui.
$installHash = "$env:GLOBALPAC_INSTALL_PASSWORD_HASH".Trim()
if ($installHash) {
    $hashMatch = [regex]::Match($installHash, '^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=(\d+)\$[A-Za-z0-9+/]{11,}\$[A-Za-z0-9+/]{16,}$')
    if (-not $hashMatch.Success) {
        throw "GLOBALPAC_INSTALL_PASSWORD_HASH nao e um hash PHC Argon2id v19"
    }
    if ([int64]$hashMatch.Groups[1].Value -lt 65536 -or [int64]$hashMatch.Groups[2].Value -lt 3) {
        throw "GLOBALPAC_INSTALL_PASSWORD_HASH com parametros fracos (minimo m=65536, t=3)"
    }
    Replace-Once -Path $authDst -Old 'pub const INSTALL_PASSWORD_HASH: &str = "";' -New ('pub const INSTALL_PASSWORD_HASH: &str = "' + $installHash + '";')
    Write-Host "Hash da senha de admin do Acesso embutido (valor omitido)."
} elseif ($env:GLOBALPAC_REQUIRE_INSTALL_HASH -eq "1") {
    throw "Secret GLOBALPAC_INSTALL_PASSWORD_HASH ausente: este build exige a senha de admin do Acesso"
} else {
    Write-Warning "GLOBALPAC_INSTALL_PASSWORD_HASH ausente: o Acesso e o cliente completo deste build recusam toda instalacao."
}

# install_me: confere a senha de admin no Acesso (silent e tela) e tira o marcador das opcoes.
Replace-Once -Path $windows -Old 'pub fn install_me(options: &str, path: String, silent: bool, debug: bool) -> ResultType<()> {' -New ("pub fn install_me(options: &str, path: String, silent: bool, debug: bool) -> ResultType<()> {`n    let globalpac_options = crate::common::globalpac_acesso_install_gate(options)?;`n    let options = globalpac_options.as_str();")

# --password no Acesso so com a senha de admin.
Replace-Once -Path (Join-Root "src\core_main.rs") -Old '} else if args[0] == "--password" {' -New ("} else if args[0] == `"--password`" && crate::common::globalpac_is_acesso() {`n            crate::common::globalpac_acesso_cli_password(&args);`n            return None;`n        } else if args[0] == `"--password`" {")

# --server do Acesso gera a senha de conexao aleatoria quando a maquina ainda nao tem.
Replace-Once -Path (Join-Root "src\core_main.rs") -Old '} else if args[0] == "--server" {' -New ("} else if args[0] == `"--server`" {`n            crate::common::globalpac_acesso_ensure_connection_password();")

# IPC: no Acesso a senha permanente so muda com a senha de admin conferida pelo servidor.
Replace-Regex-Once -Path (Join-Root "src\ipc.rs") `
    -Pattern '(\} else if name == "permanent-password" \{\r?\n)([ \t]*)if Config::is_disable_change_permanent_password\(\) \{' `
    -Replacement ('$1$2let globalpac_password = crate::common::globalpac_unwrap_permanent_password(value);' + "`n" + '$2let globalpac_authorized = globalpac_password.as_ref().map(|p| p.1).unwrap_or(false);' + "`n" + '$2let value = globalpac_password.as_ref().map(|p| p.0.clone()).unwrap_or_default();' + "`n" + '$2let globalpac_preset_password = value.clone();' + "`n" + '$2if globalpac_password.is_none() || (Config::is_disable_change_permanent_password() && !globalpac_authorized) {')

# Trocou a senha com a senha de admin: regrava a senha do preset do address book (Acesso).
Replace-Once -Path (Join-Root "src\ipc.rs") -Old 'let ack = if updated { "Y" } else { "N" }.to_owned();' -New ("if updated && globalpac_authorized {`n                        crate::common::globalpac_acesso_apply_ab_preset(&globalpac_preset_password);`n                    }`n                    " + 'let ack = if updated { "Y" } else { "N" }.to_owned();')

# Conferencia da senha pela tela de instalacao (sem gravar nada).
Replace-Once -Path (Join-Root "src\flutter_ffi.rs") -Old 'pub fn main_get_common(key: String) -> String {' -New ("pub fn main_get_common(key: String) -> String {`n    if let Some(globalpac) = crate::common::globalpac_main_get_common(&key) {`n        return globalpac;`n    }")

# Tela de instalacao do Acesso: campo da senha de admin.
$installPage = Join-Root "flutter\lib\desktop\pages\install_page.dart"
Replace-Once -Path $installPage -Old 'class _InstallPageBody extends StatefulWidget {' -New ("String _globalpacHex(String value) =>`n    utf8.encode(value).map((b) => b.toRadixString(16).padLeft(2, '0')).join();`n`nclass _InstallPageBody extends StatefulWidget {")
Replace-Once -Path $installPage -Old 'final RxBool printer = false.obs;' -New ("final RxBool printer = false.obs;`n  final TextEditingController globalpacAdmin = TextEditingController();`n  final String globalpacAppName = bind.mainGetAppNameSync();`n  bool get globalpacAcesso => globalpacAppName.contains('Acesso');`n  bool get globalpacAdminRequired => !globalpacAppName.contains('Suporte');")
$adminField = @'
if (globalpacAdminRequired)
                TextField(
                  controller: globalpacAdmin,
                  obscureText: true,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Senha de administrador Globalpac',
                    helperText: globalpacAcesso ? 'Obrigatória para instalar o Globalpac Conecta' : 'Obrigatória para instalar o Globalpac',
                  ),
                ).marginOnly(bottom: 2 * em),
              Option(startmenu, label: 'Create start menu shortcuts')
'@
Replace-Once -Path $installPage -Old "Option(startmenu, label: 'Create start menu shortcuts')" -New ($adminField.Replace("`r`n", "`n").TrimEnd())
Replace-Once -Path $installPage -Old "if (printer.value) args += ' printer';" -New ("if (printer.value) args += ' printer';`n      if (globalpacAdminRequired) args += ' globalpac-admin=`${_globalpacHex(globalpacAdmin.text)}';")
$adminCheck = @'
final installPath = controller.text;
    if (globalpacAdminRequired) {
      final ok = await bind.mainGetCommon(
          key: 'globalpac-check-admin=${_globalpacHex(globalpacAdmin.text)}');
      if (ok != 'true') {
        showToast('Senha de administrador incorreta. Instalação recusada.');
        return;
      }
    }
'@
Replace-Once -Path $installPage -Old 'final installPath = controller.text;' -New ($adminCheck.Replace("`r`n", "`n").TrimEnd())


# --- Desinstalar e parar o servico so com a senha de admin (#18) ---
Replace-Once -Path (Join-Root "src\core_main.rs") -Old 'if let Err(err) = platform::uninstall_me(true) {' -New ("if !crate::common::globalpac_acesso_uninstall_allowed(&args) {`n                    std::process::exit(3);`n                }`n                if let Err(err) = platform::uninstall_me(true) {")
Replace-Once -Path (Join-Root "src\core_main.rs") -Old 'crate::common::globalpac_acesso_ensure_connection_password();' -New ("crate::common::globalpac_acesso_ensure_connection_password();`n            #[cfg(windows)]`n            crate::common::globalpac_acesso_harden_service();")
Replace-Once -Path (Join-Root "src\ui_interface.rs") -Old 'if &key == "stop-service" {' -New ("if crate::common::globalpac_acesso_blocks_stop_service(&key, &value) {`n        return;`n    }`n    if &key == `"stop-service`" {")
Replace-Once -Path (Join-Root "src\ipc.rs") -Old 'if let Err(error) = crate::trusted_devices::config::update_options(value).await {' -New ("let value = crate::common::globalpac_filter_options(value);`n                if let Err(error) = crate::trusted_devices::config::update_options(value).await {")


# --- Aviso antes do update e sem reabrir a janela (#30) ---
Replace-Once -Path (Join-Root "src\updater.rs") -Old @'
            #[cfg(target_os = "windows")]
            update_new_version(update_msi, version, &file_path, &artifact.sha256);
'@ -New @'
            #[cfg(target_os = "windows")]
            if crate::common::globalpac_begin_auto_update(manually, version) {
                while !has_no_active_conns() {
                    log::info!("Globalpac: sessao remota ativa, update adiado");
                    std::thread::sleep(std::time::Duration::from_secs(
                        crate::globalpac_update::SESSION_POLL_SECS,
                    ));
                }
                update_new_version(update_msi, version, &file_path, &artifact.sha256);
            }
'@
Replace-Once -Path $windows -Old @'
            if main_window_sessions.is_empty() {
                log::info!("No main window process found.");
            } else {
                log::info!("Try to restore the main window process...");
                std::thread::sleep(std::time::Duration::from_millis(2000));
                // When not running as root, only spawn once since run_exe_direct
                // doesn't target specific sessions.
                let mut spawned_non_root_main = false;
                for s in main_window_sessions.clone().into_iter() {
                    if s != 0 {
                        if is_root {
                            allow_err!(run_exe_in_session(&exe, vec![], s, true));
                        } else if !spawned_non_root_main {
                            // Only spawn once for non-root since run_exe_direct doesn't take session parameter
                            allow_err!(run_exe_direct(&exe, vec![], false));
                            spawned_non_root_main = true;
                        }
                    }
                }
            }
'@ -New @'
            if main_window_sessions.is_empty() {
                log::info!("No main window process found.");
            } else {
                log::info!("Globalpac: nao reabre a janela principal apos o update.");
            }
'@
Replace-Once -Path (Join-Root "src\core_main.rs") -Old @'
                    Ok(true) => match platform::update_me(false) {
                        Ok(_) => "Updated successfully!".to_string(),
                        Err(err) => {
                            log::error!("Failed with error: {err}");
                            "Update failed!".to_string()
                        }
                    },
                };
                Toast::new(Toast::POWERSHELL_APP_ID)
                    .title(&config::APP_NAME.read().unwrap())
                    .text1(&translate(text))
                    .sound(Some(Sound::Default))
                    .duration(Duration::Short)
                    .show()
                    .ok();
                return None;
            } else if args[0] == "--after-install" {
'@ -New @'
                    Ok(true) => match platform::update_me(false) {
                        Ok(_) => {
                            if let Some((title, body)) = crate::globalpac_update::notification(
                                crate::globalpac_update::KIND_UPDATED,
                                crate::VERSION,
                                crate::common::globalpac_is_suporte(),
                                crate::common::globalpac_is_acesso(),
                            ) {
                                Toast::new(Toast::POWERSHELL_APP_ID)
                                    .title(&title)
                                    .text1(&body)
                                    .sound(Some(Sound::Default))
                                    .duration(Duration::Short)
                                    .show()
                                    .ok();
                            }
                            String::new()
                        }
                        Err(err) => {
                            log::error!("Failed with error: {err}");
                            "Falha ao atualizar.".to_string()
                        }
                    },
                };
                if !text.is_empty() {
                    Toast::new(Toast::POWERSHELL_APP_ID)
                        .title(&crate::common::globalpac_display_name())
                        .text1(&text)
                        .sound(Some(Sound::Default))
                        .duration(Duration::Short)
                        .show()
                        .ok();
                }
                return None;
            } else if args[0] == "--after-install" {
'@
Replace-Once -Path (Join-Root "src\core_main.rs") -Old '        if args[0] == "--version" {' -New @'
        if args[0] == "--globalpac-notify-available"
            || args[0] == "--globalpac-notify-updated"
        {
            #[cfg(windows)]
            {
                let kind = if args[0].ends_with("available") {
                    crate::globalpac_update::KIND_AVAILABLE
                } else {
                    crate::globalpac_update::KIND_UPDATED
                };
                let version = args.get(1).map(String::as_str).unwrap_or_default();
                if let Some((title, body)) = crate::globalpac_update::notification(
                    kind,
                    version,
                    crate::common::globalpac_is_suporte(),
                    crate::common::globalpac_is_acesso(),
                ) {
                    Toast::new(Toast::POWERSHELL_APP_ID)
                        .title(&title)
                        .text1(&body)
                        .sound(Some(Sound::Default))
                        .duration(Duration::Short)
                        .show()
                        .ok();
                }
            }
            return None;
        } else if args[0] == "--version" {
'@

# Titulo nativo da janela de instalacao. O Flutter nao chama setTitle nessa
# janela, entao o texto nasce aqui: "{app_name} - Install".
# Igual a globalpac_update::install_window_title. O app_name tecnico segue
# na busca da janela ja aberta (FindWindow).
Replace-Once -Path (Join-Root "flutter\windows\runner\main.cpp") -Old @'
  } else if (is_install_page) {
    window_title = app_name + L" - Install";
  } else {
'@ -New @'
  } else if (is_install_page) {
    // Acesso: globalpac_update::install_window_title.
    if (app_name.find(L"Acesso") != std::wstring::npos) {
      window_title = L"Globalpac Conecta - Instalar";
    } else {
      window_title = app_name + L" - Install";
    }
  } else {
'@

# Janela: so o Acesso troca o titulo. O APP_NAME tecnico continua o mesmo.
Replace-Once -Path (Join-Root "flutter\lib\common.dart") -Old @'
String getWindowName({WindowType? overrideType}) {
  final name = bind.mainGetAppNameSync();
'@ -New @'
String globalpacVisibleName(String technical) {
  // Igual a globalpac_update::ACESSO_DISPLAY_NAME. So o Acesso muda.
  if (technical.contains('Acesso')) return 'Globalpac Conecta';
  return technical;
}

String getWindowName({WindowType? overrideType}) {
  final name = globalpacVisibleName(bind.mainGetAppNameSync());
'@

# Dica da bandeja. O id do icone continua o nome tecnico.
Replace-Once -Path (Join-Root "src\tray.rs") -Old @'
            format!(
                "{} {}",
                crate::get_app_name(),
                translate("Service is running".to_owned()),
            )
        } else {
            format!(
                "{} - {}\n{}",
                crate::get_app_name(),
'@ -New @'
            format!(
                "{} {}",
                crate::common::globalpac_display_name(),
                translate("Service is running".to_owned()),
            )
        } else {
            format!(
                "{} - {}\n{}",
                crate::common::globalpac_display_name(),
'@

# Atalho, menu Iniciar e nome em Aplicativos. A pasta e o servico nao mudam.
Replace-Once -Path (Join-Root "src\platform\windows.rs") -Old @'
{dels}
{import_config}
{after_install}
{sleep}
    ",
        display_icon = shortcut_icon_location.as_deref().unwrap_or(exe.as_str()),
'@ -New @'
{dels}
{import_config}
{after_install}
{globalpac_visible}
{sleep}
    ",
        globalpac_visible = crate::common::globalpac_visible_name_cmds("install"),
        display_icon = shortcut_icon_location.as_deref().unwrap_or(exe.as_str()),
'@
Replace-Once -Path (Join-Root "src\platform\windows.rs") -Old @'
{install_printer_cmd}
{sleep}
    ",
        app_name = app_name,
'@ -New @'
{install_printer_cmd}
{globalpac_visible}
{sleep}
    ",
        globalpac_visible = crate::common::globalpac_visible_name_cmds("update"),
        app_name = app_name,
'@
Replace-Once -Path (Join-Root "src\platform\windows.rs") -Old @'
    if exist \"%PUBLIC%\\Desktop\\{app_name}.lnk\" del /f /q \"%PUBLIC%\\Desktop\\{app_name}.lnk\"
    if exist \"%PROGRAMDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\{app_name} Tray.lnk\" del /f /q \"%PROGRAMDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\{app_name} Tray.lnk\"
    ",
        before_uninstall=get_before_uninstall(kill_self)?,
'@ -New @'
    if exist \"%PUBLIC%\\Desktop\\{app_name}.lnk\" del /f /q \"%PUBLIC%\\Desktop\\{app_name}.lnk\"
    if exist \"%PROGRAMDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\{app_name} Tray.lnk\" del /f /q \"%PROGRAMDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\{app_name} Tray.lnk\"
    {globalpac_visible}
    ",
        globalpac_visible = crate::common::globalpac_visible_name_cmds("uninstall"),
        before_uninstall=get_before_uninstall(kill_self)?,
'@

# Notificacao de instalacao silenciosa usa o nome visivel.
Replace-Once -Path (Join-Root "src\core_main.rs") -Old '.title(&config::APP_NAME.read().unwrap())' -New '.title(&crate::common::globalpac_display_name())'


# --- Acesso continuo opt-in no Suporte instalado (#55) ---
# Logica pura em brand\rust\src\globalpac_continuo.rs. So o Suporte instalado no Windows mostra e usa.
Copy-Item (Join-Path $brand "rust\src\globalpac_continuo.rs") (Join-Root "src\globalpac_continuo.rs") -Force
Replace-Once -Path (Join-Root "src\lib.rs") -Old "pub mod globalpac_auth;" -New "pub mod globalpac_auth;`npub mod globalpac_continuo;"

$continuoGlue = @'

// Acesso continuo (#55): o Suporte instalado no Windows pode deixar a equipe entrar com uma senha
// fixa criada pelo cliente. Enquanto ligado, so a senha fixa vale. Revogar volta ao uso unico.
// A senha fixa fica em preset-address-book-password (fora do alcance de estrategia do Console)
// e vai ao Console pelo heartbeat, nunca para log.
pub fn globalpac_continuo_disponivel() -> bool {
    #[cfg(windows)]
    let rodando_instalado =
        crate::platform::is_installed() && crate::platform::is_cur_exe_the_installed();
    #[cfg(not(windows))]
    let rodando_instalado = false;
    crate::globalpac_continuo::disponivel(
        cfg!(windows),
        globalpac_is_suporte(),
        globalpac_is_portatil(),
        rodando_instalado,
    )
}

pub fn globalpac_continuo_ativo() -> bool {
    globalpac_continuo_disponivel()
        && crate::globalpac_continuo::ativo(&config::Config::get_option(
            crate::globalpac_continuo::OPTION_ATIVO,
        ))
}

// Campos do heartbeat: "on" com a senha fixa, ou "off". O Console repete a cada envio,
// entao uma falha de rede se corrige sozinha no proximo heartbeat.
pub fn globalpac_continuo_heartbeat(v: &mut serde_json::Value) {
    use crate::globalpac_continuo as c;
    if !globalpac_continuo_disponivel() {
        return;
    }
    let senha = config::Config::get_option("preset-address-book-password");
    if globalpac_continuo_ativo() && !senha.is_empty() {
        v[c::HEARTBEAT_ESTADO] = serde_json::json!("on");
        v[c::HEARTBEAT_SENHA] = serde_json::json!(senha);
    } else {
        v[c::HEARTBEAT_ESTADO] = serde_json::json!("off");
    }
}

// Comandos da tela (mainGetCommon). Rodam na UI e mudam o servico pelo IPC, sem UAC.
pub fn globalpac_continuo_comando(key: &str) -> Option<String> {
    use crate::globalpac_continuo as c;
    if key == c::CMD_ESTADO {
        let estado = if !globalpac_continuo_disponivel() {
            "indisponivel"
        } else if globalpac_continuo_ativo() {
            "ativo"
        } else {
            "inativo"
        };
        return Some(estado.to_owned());
    }
    if let Some(hex) = key.strip_prefix(c::CMD_ATIVAR) {
        if !globalpac_continuo_disponivel() {
            return Some("indisponivel".to_owned());
        }
        let Some(senha) = c::hex_decode(hex) else {
            return Some("senha-invalida".to_owned());
        };
        if !c::senha_valida(&senha) {
            return Some("senha-invalida".to_owned());
        }
        return Some(globalpac_continuo_ativar(&senha));
    }
    if key == c::CMD_REVOGAR {
        if !globalpac_continuo_disponivel() {
            return Some("indisponivel".to_owned());
        }
        return Some(globalpac_continuo_revogar());
    }
    None
}

fn globalpac_continuo_ativar(senha: &str) -> String {
    use crate::globalpac_continuo as c;
    // Primeiro a senha fixa; se o servico recusar, nada muda.
    match crate::ipc::set_permanent_password_with_ack(senha.to_owned()) {
        Ok(true) => {}
        _ => return "falha-servico".to_owned(),
    }
    crate::ipc::set_option("preset-address-book-password", senha);
    crate::ipc::set_option(c::OPTION_ATIVO, "Y");
    // So a senha fixa vale enquanto estiver ligado.
    crate::ipc::set_option("verification-method", "use-permanent-password");
    hbb_common::log::info!("Globalpac Suporte: acesso continuo ativado");
    "ok".to_owned()
}

fn globalpac_continuo_revogar() -> String {
    use crate::globalpac_continuo as c;
    // Limpa a senha fixa no servico. O proprio servico derruba as sessoes abertas (ipc.rs).
    match crate::ipc::set_permanent_password_with_ack(String::new()) {
        Ok(true) => {}
        _ => return "falha-servico".to_owned(),
    }
    crate::ipc::set_option("preset-address-book-password", "");
    crate::ipc::set_option(c::OPTION_ATIVO, "");
    crate::ipc::set_option("verification-method", "use-temporary-password");
    // Volta ao uso unico com senha nova.
    crate::ui_interface::update_temporary_password();
    hbb_common::log::info!("Globalpac Suporte: acesso continuo revogado");
    "ok".to_owned()
}

fn globalpac_continuo_revogar_tx() -> &'static hbb_common::tokio::sync::watch::Sender<u64> {
    static TX: std::sync::OnceLock<hbb_common::tokio::sync::watch::Sender<u64>> = std::sync::OnceLock::new();
    TX.get_or_init(|| hbb_common::tokio::sync::watch::channel(0u64).0)
}

pub fn globalpac_continuo_revogar_rx() -> hbb_common::tokio::sync::watch::Receiver<u64> {
    globalpac_continuo_revogar_tx().subscribe()
}

// No servico: depois de limpar a senha permanente pelo Revogar, derruba quem estiver conectado.
pub fn globalpac_continuo_apos_senha_permanente(valor: &str, atualizado: bool) {
    if atualizado && valor.is_empty() && globalpac_continuo_ativo() {
        globalpac_continuo_revogar_tx().send_modify(|n| *n = n.wrapping_add(1));
        hbb_common::log::info!("Globalpac Suporte: sessoes encerradas ao revogar o acesso continuo");
    }
}
'@
$commonText = [System.IO.File]::ReadAllText($common)
$utf8nb = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($common, $commonText + $continuoGlue, $utf8nb)

# Suporte instalado fala com o Console (heartbeat) para entrar e sair da agenda "Clientes".
Replace-Once -Path $common -Old '    if ti_client || globalpac_is_acesso() {' -New '    if ti_client || globalpac_is_acesso() || globalpac_continuo_disponivel() {'

# Ao abrir, mantem o modo escolhido: so senha fixa se o acesso continuo estiver ligado.
# Ancora de uma linha (o checkout do Windows vem com CRLF).
Replace-Once -Path $common -Old '        "use-temporary-password".to_owned(),' -New '        (if globalpac_continuo_ativo() { "use-permanent-password" } else { "use-temporary-password" }).to_owned(),'

# Heartbeat leva o estado do acesso continuo.
Replace-Once -Path (Join-Root "src\hbbs_http\sync.rs") -Old 'let response = crate::post_request(url.clone(), v.to_string(), "").await;' -New ("crate::common::globalpac_continuo_heartbeat(&mut v);`n                " + 'let response = crate::post_request(url.clone(), v.to_string(), "").await;')

# Comandos da tela.
Replace-Once -Path (Join-Root "src\flutter_ffi.rs") -Old 'pub fn main_get_common(key: String) -> String {' -New ("pub fn main_get_common(key: String) -> String {`n    if let Some(globalpac) = crate::common::globalpac_continuo_comando(&key) {`n        return globalpac;`n    }")

# Servico: revogar derruba as sessoes abertas.
Replace-Once -Path (Join-Root "src\ipc.rs") -Old 'let ack = if updated { "Y" } else { "N" }.to_owned();' -New ("crate::common::globalpac_continuo_apos_senha_permanente(&globalpac_preset_password, updated);`n                    " + 'let ack = if updated { "Y" } else { "N" }.to_owned();')
$continuoConn = Join-Root "src\server\connection.rs"
Replace-Once -Path $continuoConn -Old '        let mut manual_disconnect = false;' -New ("        let mut rx_globalpac_revogar = crate::common::globalpac_continuo_revogar_rx();`n        let mut manual_disconnect = false;")
Replace-Once -Path $continuoConn -Old '                _ = unauthorized_evicted(&conn.unauthorized_id) => {' -New ("                Ok(()) = rx_globalpac_revogar.changed() => {`n                    conn.chat_unanswered = false;`n                    conn.file_transferred = false;`n                    manual_disconnect = true;`n                    conn.send_close_reason_no_retry(`"Acesso continuo revogado.`").await;`n                    conn.on_close(`"globalpac continuous access revoked`", true).await;`n                    break;`n                }`n                _ = unauthorized_evicted(&conn.unauthorized_id) => {")

# Tela principal do Suporte instalado.
$continuoDart = Join-Root "flutter\lib\desktop\pages\desktop_home_page.dart"
Copy-Item (Join-Path $brand "flutter\globalpac_continuo.dart") (Join-Root "flutter\lib\common\widgets\globalpac_continuo.dart") -Force
Replace-Once -Path $continuoDart -Old "import 'package:flutter_hbb/common/widgets/custom_password.dart';" -New "import 'package:flutter_hbb/common/widgets/custom_password.dart';`nimport 'package:flutter_hbb/common/widgets/globalpac_continuo.dart';"
Replace-Once -Path $continuoDart -Old "      if (!isOutgoingOnly) buildPasswordBoard(context)," -New "      if (!isOutgoingOnly) buildPasswordBoard(context),`n      const GlobalpacContinuo(),"

# Tela de carregamento na partida: reproduz a PageLoading do @globalpac-ti/ui 0.14.0, com o fundo do globo.
# O arquivo fica em brand\flutter; aqui entram a copia e duas ancoras em main.dart.
Copy-Item (Join-Path $brand "flutter\globalpac_loading.dart") (Join-Root "flutter\lib\common\widgets\globalpac_loading.dart") -Force
$mainDart = Join-Root "flutter\lib\main.dart"
Replace-Once -Path $mainDart -Old "import 'package:flutter_hbb/desktop/pages/install_page.dart';" -New "import 'package:flutter_hbb/desktop/pages/install_page.dart';`nimport 'package:flutter_hbb/common/widgets/globalpac_loading.dart';"
Replace-Once -Path $mainDart -Old @'
  // register uni links
  await initEnv(kAppTypeMain);
  checkUpdate();
'@ -New @'
  // register uni links
  await initEnv(kAppTypeMain);
  // Mostra a tela de carregamento enquanto o resto da partida roda. Com argumento
  // (link rustdesk-globalpac://...) a janela principal pode ficar oculta: nao mostra.
  if (kBootArgs.isEmpty) {
    runApp(GlobalpacLoadingApp(
        escuro: MyTheme.currentThemeMode() == ThemeMode.dark));
    windowManager.waitUntilReadyToShow(
        getHiddenTitleBarWindowOptions(isMainWindow: true), () async {
      await restoreWindowPosition(WindowType.Main);
      await windowManager.show();
      await windowManager.setOpacity(1);
    });
  }
  checkUpdate();
'@

# Previa da tela no app da TI (#20): so o cliente completo. As telas ficam em brand\flutter (arquivos proprios);
# aqui entram so as ancoras de uma linha na agenda. Suporte e Conecta ficam de fora no proprio Dart
# (GlobalpacPreview.clienteCompleto) e no servidor (grupo TI + 2FA).
$widgetsDir = Join-Root "flutter\lib\common\widgets"
Copy-Item (Join-Path $brand "flutter\globalpac_preview.dart") (Join-Path $widgetsDir "globalpac_preview.dart") -Force
Copy-Item (Join-Path $brand "flutter\globalpac_preview_ui.dart") (Join-Path $widgetsDir "globalpac_preview_ui.dart") -Force
$peerCardDart = Join-Path $widgetsDir "peer_card.dart"
Replace-Once -Path $peerCardDart -Old "import 'package:flutter_hbb/common/widgets/dialog.dart';" -New ("import 'package:flutter_hbb/common/widgets/dialog.dart';`nimport 'package:flutter_hbb/common/widgets/globalpac_preview_ui.dart';")
Replace-Once -Path $peerCardDart -Old 'stateGlobal.isPortrait.isTrue ? _buildPortrait() : _buildLandscape());' -New 'stateGlobal.isPortrait.isTrue ? _buildPortrait() : _buildLandscape()).globalpacPrevia(widget.peer, widget.tab);'
Replace-Once -Path $peerCardDart -Old 'menuItems.add(_existIn());' -New ("final globalpacPrevia = globalpacPreviewMenuItem(peer, super.menuPadding);`n    if (globalpacPrevia != null) menuItems.add(globalpacPrevia);`n    menuItems.add(_existIn());")
$addressBookDart = Join-Path $widgetsDir "address_book.dart"
Replace-Once -Path $addressBookDart -Old "import 'package:flutter_hbb/common/widgets/peers_view.dart';" -New ("import 'package:flutter_hbb/common/widgets/globalpac_preview_ui.dart';`nimport 'package:flutter_hbb/common/widgets/peers_view.dart';")
Replace-Once -Path $addressBookDart -Old '_buildAbPermission(),' -New ("_buildAbPermission(),`n                    const GlobalpacPreviewChave(),")
$abModelDart = Join-Root "flutter\lib\models\ab_model.dart"
Replace-Once -Path $abModelDart -Old "import 'package:flutter_hbb/common/widgets/peers_view.dart';" -New ("import 'package:flutter_hbb/common/widgets/globalpac_preview.dart';`nimport 'package:flutter_hbb/common/widgets/peers_view.dart';")
Replace-Once -Path $abModelDart -Old 'final u = Peer.fromJson(profile);' -New ("GlobalpacPreview.instance.lembrarMaquina(profile);`n                final u = Peer.fromJson(profile);")

Write-Host "Marca Globalpac aplicada em $root"
