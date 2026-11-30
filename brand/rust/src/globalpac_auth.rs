//! Senha de administrador do Globalpac Acesso (issues #17 e #18).
//!
//! Este arquivo não depende do RustDesk: o `brand/apply.ps1` copia ele para
//! `src/globalpac_auth.rs` e troca a constante `INSTALL_PASSWORD_HASH` pelo hash
//! Argon2id que vem do secret `GLOBALPAC_INSTALL_PASSWORD_HASH`. A senha em texto
//! nunca entra no repositório, no binário nem nos logs.

use argon2::{
    password_hash::{PasswordHash, PasswordVerifier},
    Argon2, Params,
};

/// Hash PHC Argon2id da senha de admin. Vazio = build sem secret: o Acesso recusa tudo.
pub const INSTALL_PASSWORD_HASH: &str = ""; // GLOBALPAC_INSTALL_PASSWORD_HASH

/// Parâmetros mínimos do Argon2id: 64 MiB de memória e 3 passadas.
pub const MIN_MEMORY_KIB: u32 = 65_536;
pub const MIN_TIME_COST: u32 = 3;

/// Marcador que a tela de instalação acrescenta às opções do `install_me`.
pub const OPTIONS_TOKEN: &str = "globalpac-admin=";
/// Prefixo do valor enviado pelo IPC quando a troca de senha foi autorizada.
pub const IPC_PREFIX: &str = "\u{1}globalpac-admin\u{1}";
/// Chave do `main_get_common` usada pela tela para conferir a senha antes de instalar.
pub const CHECK_KEY: &str = "globalpac-check-admin=";

/// Tamanho da senha de conexão gerada para cada máquina.
pub const CONNECTION_PASSWORD_LEN: usize = 20;
/// Sem caracteres parecidos (0/O, 1/l/I) para a TI conseguir ditar a senha.
const CONNECTION_ALPHABET: &[u8] = b"ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";

#[derive(Debug, PartialEq, Eq, Clone, Copy)]
pub enum HashError {
    /// Nenhum hash embutido (secret ausente no build).
    Missing,
    /// Não é um hash PHC Argon2id v19 válido.
    Invalid,
    /// Argon2id com parâmetros abaixo do mínimo.
    Weak,
}

/// Confere se o hash é Argon2id v19 com parâmetros fortes.
pub fn check_hash(phc: &str) -> Result<(), HashError> {
    let phc = phc.trim();
    if phc.is_empty() {
        return Err(HashError::Missing);
    }
    let parsed = PasswordHash::new(phc).map_err(|_| HashError::Invalid)?;
    if parsed.algorithm.as_str() != "argon2id" || parsed.version != Some(0x13) {
        return Err(HashError::Invalid);
    }
    if parsed.salt.is_none() || parsed.hash.is_none() {
        return Err(HashError::Invalid);
    }
    let params = Params::try_from(&parsed).map_err(|_| HashError::Invalid)?;
    if params.m_cost() < MIN_MEMORY_KIB || params.t_cost() < MIN_TIME_COST {
        return Err(HashError::Weak);
    }
    Ok(())
}

/// Confere a senha contra um hash PHC. Hash fraco, ausente ou inválido nunca aceita.
pub fn verify_with_hash(phc: &str, password: &str) -> bool {
    if password.is_empty() || check_hash(phc).is_err() {
        return false;
    }
    let Ok(parsed) = PasswordHash::new(phc.trim()) else {
        return false;
    };
    Argon2::default()
        .verify_password(password.as_bytes(), &parsed)
        .is_ok()
}

/// Confere a senha de admin contra o hash embutido no build.
pub fn verify_admin_password(password: &str) -> bool {
    verify_with_hash(INSTALL_PASSWORD_HASH, password)
}

pub fn hex_encode(value: &str) -> String {
    value.bytes().map(|b| format!("{b:02x}")).collect()
}

pub fn hex_decode(value: &str) -> Option<String> {
    let value = value.trim();
    if value.len() % 2 != 0 {
        return None;
    }
    let bytes = (0..value.len())
        .step_by(2)
        .map(|i| value.get(i..i + 2).and_then(|h| u8::from_str_radix(h, 16).ok()))
        .collect::<Option<Vec<u8>>>()?;
    String::from_utf8(bytes).ok()
}

/// Separa o marcador da senha de admin das opções de instalação.
/// A senha vai em hexadecimal para não ativar sem querer "printer", "desktopicon" etc.
pub fn take_options_token(options: &str) -> (String, Option<String>) {
    let mut password = None;
    let mut rest = Vec::new();
    for part in options.split_whitespace() {
        if let Some(hex) = part.strip_prefix(OPTIONS_TOKEN) {
            password = hex_decode(hex).or(Some(String::new()));
        } else {
            rest.push(part);
        }
    }
    let rest = if rest.is_empty() {
        String::new()
    } else {
        format!(" {}", rest.join(" "))
    };
    (rest, password)
}

/// Lê `--admin-password VALOR` dos argumentos.
pub fn admin_password_from_args(args: &[String]) -> Option<String> {
    args.windows(2)
        .find(|pair| pair[0] == "--admin-password")
        .map(|pair| pair[1].clone())
        .filter(|value| !value.is_empty())
}

/// Lê `--password VALOR` dos argumentos (ignora valores que parecem outra opção).
pub fn password_from_args(args: &[String]) -> Option<String> {
    args.windows(2)
        .find(|pair| pair[0] == "--password")
        .map(|pair| pair[1].clone())
        .filter(|value| !value.is_empty() && !value.starts_with('-'))
}

/// Monta o valor de IPC para trocar a senha permanente com a senha de admin.
pub fn wrap_ipc_password(admin_password: &str, new_password: &str) -> String {
    format!("{IPC_PREFIX}{}\u{1}{new_password}", hex_encode(admin_password))
}

#[derive(Debug, PartialEq, Eq)]
pub enum IpcPassword {
    /// Troca comum, sem senha de admin.
    Plain(String),
    /// Troca com a senha de admin (ainda não conferida).
    WithAdmin { admin: String, new_password: String },
    /// Prefixo presente, mas conteúdo quebrado: recusar.
    Malformed,
}

pub fn unwrap_ipc_password(value: &str) -> IpcPassword {
    let Some(rest) = value.strip_prefix(IPC_PREFIX) else {
        return IpcPassword::Plain(value.to_owned());
    };
    let Some((hex, new_password)) = rest.split_once('\u{1}') else {
        return IpcPassword::Malformed;
    };
    match hex_decode(hex) {
        Some(admin) if !admin.is_empty() && !new_password.is_empty() => IpcPassword::WithAdmin {
            admin,
            new_password: new_password.to_owned(),
        },
        _ => IpcPassword::Malformed,
    }
}

/// Gera a senha de conexão aleatória. `fill` deve vir de um gerador criptográfico (OsRng).
/// Usa rejeição para não enviesar o alfabeto.
pub fn generate_connection_password(mut fill: impl FnMut(&mut [u8])) -> String {
    let n = CONNECTION_ALPHABET.len();
    let limit = 256 - (256 % n);
    let mut out = String::with_capacity(CONNECTION_PASSWORD_LEN);
    let mut buf = [0u8; 64];
    while out.len() < CONNECTION_PASSWORD_LEN {
        fill(&mut buf);
        for &b in buf.iter() {
            if (b as usize) < limit {
                out.push(CONNECTION_ALPHABET[b as usize % n] as char);
                if out.len() == CONNECTION_PASSWORD_LEN {
                    break;
                }
            }
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use argon2::{password_hash::SaltString, Algorithm, PasswordHasher, Version};
    use rand_core::{OsRng, RngCore};

    fn hash_with(password: &str, m: u32, t: u32) -> String {
        let salt = SaltString::generate(&mut OsRng);
        let params = Params::new(m, t, 1, None).unwrap();
        Argon2::new(Algorithm::Argon2id, Version::V0x13, params)
            .hash_password(password.as_bytes(), &salt)
            .unwrap()
            .to_string()
    }

    #[test]
    fn hash_vazio_recusa_tudo() {
        assert_eq!(check_hash(""), Err(HashError::Missing));
        assert!(!verify_with_hash("", "qualquer"));
        // O arquivo do repositório não traz hash: o Acesso sem secret recusa a instalação.
        assert!(!verify_admin_password("qualquer"));
    }

    #[test]
    fn senha_certa_e_errada() {
        let phc = hash_with("senha-de-teste-longa", MIN_MEMORY_KIB, MIN_TIME_COST);
        assert_eq!(check_hash(&phc), Ok(()));
        assert!(verify_with_hash(&phc, "senha-de-teste-longa"));
        assert!(!verify_with_hash(&phc, "senha-de-teste-longA"));
        assert!(!verify_with_hash(&phc, ""));
    }

    #[test]
    fn hash_de_outra_ferramenta() {
        // Gerado com argon2-cffi (Python) só para teste; não é a senha real.
        let phc = "$argon2id$v=19$m=65536,t=3,p=1$JxOGX5el72PiBSFcPOPSrg$P3+sWv0pfWNkqO9lJHroDz5hQTKB3k3vGJWQXKGvd0E";
        assert_eq!(check_hash(phc), Ok(()));
        assert!(verify_with_hash(phc, "teste-local-nao-secreto"));
        assert!(!verify_with_hash(phc, "teste-local-nao-secret"));
    }

    #[test]
    fn parametros_fracos_sao_recusados() {
        let phc = hash_with("senha", 1024, 1);
        assert_eq!(check_hash(&phc), Err(HashError::Weak));
        assert!(!verify_with_hash(&phc, "senha"));
    }

    #[test]
    fn outros_algoritmos_sao_recusados() {
        let salt = SaltString::generate(&mut OsRng);
        let params = Params::new(MIN_MEMORY_KIB, MIN_TIME_COST, 1, None).unwrap();
        let phc = Argon2::new(Algorithm::Argon2i, Version::V0x13, params)
            .hash_password(b"senha", &salt)
            .unwrap()
            .to_string();
        assert_eq!(check_hash(&phc), Err(HashError::Invalid));
        assert_eq!(check_hash("texto-puro"), Err(HashError::Invalid));
    }

    #[test]
    fn hex_ida_e_volta() {
        for s in ["", "abc", "senha com espaço", "çãé€", "printer desktopicon"] {
            assert_eq!(hex_decode(&hex_encode(s)).as_deref(), Some(s));
        }
        assert_eq!(hex_decode("zz"), None);
        assert_eq!(hex_decode("abc"), None);
    }

    #[test]
    fn marcador_das_opcoes() {
        let opts = format!(" startmenu {}{} printer", OPTIONS_TOKEN, hex_encode("desktopicon!"));
        let (rest, pw) = take_options_token(&opts);
        assert_eq!(pw.as_deref(), Some("desktopicon!"));
        assert_eq!(rest, " startmenu printer");
        assert!(!rest.contains("desktopicon"));
        assert_eq!(take_options_token(" startmenu"), (" startmenu".to_owned(), None));
        assert_eq!(take_options_token(""), (String::new(), None));
        // Marcador quebrado vira senha vazia, que nunca confere.
        assert_eq!(take_options_token("globalpac-admin=zz").1.as_deref(), Some(""));
    }

    #[test]
    fn argumentos() {
        let args: Vec<String> = ["--silent-install", "--admin-password", "adm", "--password", "con"]
            .iter()
            .map(|s| s.to_string())
            .collect();
        assert_eq!(admin_password_from_args(&args).as_deref(), Some("adm"));
        assert_eq!(password_from_args(&args).as_deref(), Some("con"));
        let args: Vec<String> = ["--silent-install", "--password", "--admin-password"]
            .iter()
            .map(|s| s.to_string())
            .collect();
        assert_eq!(password_from_args(&args), None);
        assert_eq!(admin_password_from_args(&args), None);
    }

    #[test]
    fn ipc_com_senha_de_admin() {
        let v = wrap_ipc_password("adm\u{1}x", "nova");
        assert_eq!(
            unwrap_ipc_password(&v),
            IpcPassword::WithAdmin { admin: "adm\u{1}x".into(), new_password: "nova".into() }
        );
        assert_eq!(unwrap_ipc_password("comum"), IpcPassword::Plain("comum".into()));
        assert_eq!(unwrap_ipc_password(&format!("{IPC_PREFIX}zz\u{1}nova")), IpcPassword::Malformed);
        assert_eq!(unwrap_ipc_password(&format!("{IPC_PREFIX}6162")), IpcPassword::Malformed);
        assert_eq!(unwrap_ipc_password(&wrap_ipc_password("adm", "")), IpcPassword::Malformed);
    }

    #[test]
    fn senha_de_conexao_aleatoria() {
        let a = generate_connection_password(|b| OsRng.fill_bytes(b));
        let b = generate_connection_password(|b| OsRng.fill_bytes(b));
        assert_eq!(a.len(), CONNECTION_PASSWORD_LEN);
        assert!(a.bytes().all(|c| CONNECTION_ALPHABET.contains(&c)));
        assert_ne!(a, b);
        // Bytes acima do limite de rejeição são descartados, sem travar.
        let mut calls = 0;
        let s = generate_connection_password(|buf| {
            calls += 1;
            let v = if calls == 1 { 255 } else { 7 };
            buf.iter_mut().for_each(|x| *x = v);
        });
        assert_eq!(s, "H".repeat(CONNECTION_PASSWORD_LEN));
        assert_eq!(calls, 2);
    }
}
