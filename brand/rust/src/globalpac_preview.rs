//! Previa da tela antes de conectar (#20).
//!
//! Logica pura, testada com `cargo test` em brand/rust. O apply.ps1 copia este
//! arquivo para o RustDesk; a captura (GDI) e o envio ficam no common.rs.
//!
//! Fluxo: a TI pede no Console -> o Console responde o proximo heartbeat com
//! `globalpac_preview` -> o processo `--server` do Conecta (ja na sessao do
//! usuario) tira UMA captura pequena e manda para o Console, que repassa a quem
//! pediu e apaga. Nada fica no disco da maquina.

use std::sync::atomic::AtomicBool;

/// Campo na resposta do heartbeat.
pub const HEARTBEAT_FIELD: &str = "globalpac_preview";
/// Rota do Console que recebe a captura.
pub const RESPONSE_PATH: &str = "/api/remoto/previa/resposta";

pub const DEFAULT_WIDTH: u32 = 320;
pub const MIN_WIDTH: u32 = 160;
pub const MAX_WIDTH: u32 = 480;
pub const DEFAULT_QUALITY: u8 = 50;
/// O Console recusa JPEG maior que isto.
pub const MAX_JPEG_BYTES: usize = 60_000;
/// Sem entrada de teclado ou mouse por este tempo, a maquina conta como ociosa.
pub const IDLE_SECS: u64 = 5 * 60;

/// Uma captura por vez, mesmo que cheguem dois pedidos seguidos.
pub static BUSY: AtomicBool = AtomicBool::new(false);

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Request {
    pub nonce: String,
    pub width: u32,
    pub quality: u8,
}

impl Request {
    /// Valida o pedido do Console. Nonce: 64 hex. Largura e qualidade ficam em
    /// limites seguros, mesmo que o servidor mande outra coisa.
    pub fn parse(nonce: Option<&str>, width: Option<u64>, quality: Option<u64>) -> Option<Self> {
        let nonce = nonce?;
        if nonce.len() != 64 || !nonce.bytes().all(|b| b.is_ascii_hexdigit()) {
            return None;
        }
        let width = width
            .map(|w| w.clamp(MIN_WIDTH as u64, MAX_WIDTH as u64) as u32)
            .unwrap_or(DEFAULT_WIDTH);
        let quality = quality
            .map(|q| q.clamp(10, 80) as u8)
            .unwrap_or(DEFAULT_QUALITY);
        Some(Self {
            nonce: nonce.to_ascii_lowercase(),
            width,
            quality,
        })
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Situacao {
    Logado,
    Ocioso,
    Bloqueado,
    SemUsuario,
}

impl Situacao {
    pub fn as_str(self) -> &'static str {
        match self {
            Situacao::Logado => "logado",
            Situacao::Ocioso => "ocioso",
            Situacao::Bloqueado => "bloqueado",
            Situacao::SemUsuario => "sem_usuario",
        }
    }

    /// Tela bloqueada ou sem ninguem logado: manda so a situacao, sem imagem.
    pub fn captura(self) -> bool {
        matches!(self, Situacao::Logado | Situacao::Ocioso)
    }
}

pub fn situacao(locked: bool, prelogin: bool, idle_secs: Option<u64>) -> Situacao {
    if prelogin {
        Situacao::SemUsuario
    } else if locked {
        Situacao::Bloqueado
    } else if idle_secs.map(|s| s >= IDLE_SECS).unwrap_or(false) {
        Situacao::Ocioso
    } else {
        Situacao::Logado
    }
}

/// Tamanho da miniatura mantendo a proporcao. Nunca aumenta a imagem.
pub fn scaled_size(screen_w: u32, screen_h: u32, max_w: u32) -> (u32, u32) {
    let screen_w = screen_w.max(1);
    let screen_h = screen_h.max(1);
    let w = screen_w.min(max_w.max(1));
    let h = ((screen_h as u64 * w as u64 + screen_w as u64 / 2) / screen_w as u64).max(1) as u32;
    (w, h)
}

/// BGRA de cima para baixo (GetDIBits com altura negativa) para RGB.
pub fn bgra_to_rgb(bgra: &[u8], width: u32, height: u32) -> Option<Vec<u8>> {
    let pixels = (width as usize).checked_mul(height as usize)?;
    if bgra.len() < pixels.checked_mul(4)? {
        return None;
    }
    let mut rgb = Vec::with_capacity(pixels * 3);
    for px in bgra.chunks_exact(4).take(pixels) {
        rgb.extend_from_slice(&[px[2], px[1], px[0]]);
    }
    Some(rgb)
}

/// JPEG que cabe no limite do Console. Tenta a qualidade pedida e baixa se precisar.
pub fn encode_jpeg(rgb: &[u8], width: u32, height: u32, quality: u8) -> Result<Vec<u8>, String> {
    use image::codecs::jpeg::JpegEncoder;
    if rgb.len() != (width as usize) * (height as usize) * 3 {
        return Err("tamanho da imagem invalido".to_owned());
    }
    for q in [quality, 35, 20] {
        if q > quality {
            continue;
        }
        let mut out = Vec::new();
        JpegEncoder::new_with_quality(&mut out, q)
            .encode(rgb, width, height, image::ColorType::Rgb8)
            .map_err(|e| format!("falha no JPEG: {e}"))?;
        if out.len() <= MAX_JPEG_BYTES {
            return Ok(out);
        }
    }
    Err("captura grande demais".to_owned())
}

fn is_local_host(host: &str) -> bool {
    let host = host.trim_start_matches('[').split(']').next().unwrap_or(host);
    if host.eq_ignore_ascii_case("localhost") || host == "::1" {
        return true;
    }
    let parts: Vec<u8> = host.split('.').filter_map(|p| p.parse().ok()).collect();
    if parts.len() != 4 || host.split('.').count() != 4 {
        return false;
    }
    matches!(
        (parts[0], parts[1]),
        (127, _) | (10, _) | (192, 168) | (172, 16..=31)
    )
}

/// URL de resposta a partir da URL do heartbeat.
///
/// O heartbeat do Conecta vai para `http://servidor:21114/api/heartbeat`. A
/// imagem nunca vai em HTTP aberto pela internet: host publico passa para
/// `https://servidor` (sem a porta 21114). HTTP so fica para localhost e IP de
/// rede interna (lab).
pub fn response_url(heartbeat_url: &str) -> Option<String> {
    let base = heartbeat_url.trim().strip_suffix("/api/heartbeat")?;
    if let Some(rest) = base.strip_prefix("https://") {
        if rest.is_empty() || rest.contains('/') || rest.contains('@') {
            return None;
        }
        return Some(format!("https://{rest}{RESPONSE_PATH}"));
    }
    let rest = base.strip_prefix("http://")?;
    if rest.is_empty() || rest.contains('/') || rest.contains('@') {
        return None;
    }
    let host = if rest.starts_with('[') {
        rest.split_inclusive(']').next().unwrap_or(rest)
    } else {
        rest.split(':').next().unwrap_or(rest)
    };
    if host.is_empty() {
        return None;
    }
    if is_local_host(host) {
        Some(format!("http://{rest}{RESPONSE_PATH}"))
    } else {
        Some(format!("https://{host}{RESPONSE_PATH}"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const NONCE: &str = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef";

    #[test]
    fn pedido_valido_e_limites() {
        let r = Request::parse(Some(NONCE), Some(320), Some(50)).unwrap();
        assert_eq!(r, Request { nonce: NONCE.to_owned(), width: 320, quality: 50 });
        let r = Request::parse(Some(&NONCE.to_uppercase()), Some(4000), Some(100)).unwrap();
        assert_eq!((r.width, r.quality), (MAX_WIDTH, 80));
        assert_eq!(r.nonce, NONCE);
        let r = Request::parse(Some(NONCE), Some(1), None).unwrap();
        assert_eq!((r.width, r.quality), (MIN_WIDTH, DEFAULT_QUALITY));
        assert_eq!(Request::parse(Some(NONCE), None, None).unwrap().width, DEFAULT_WIDTH);
    }

    #[test]
    fn pedido_invalido() {
        assert!(Request::parse(None, None, None).is_none());
        assert!(Request::parse(Some("abc"), None, None).is_none());
        assert!(Request::parse(Some(&"g".repeat(64)), None, None).is_none());
        assert!(Request::parse(Some(&"a".repeat(65)), None, None).is_none());
    }

    #[test]
    fn situacao_da_maquina() {
        assert_eq!(situacao(false, false, Some(10)), Situacao::Logado);
        assert_eq!(situacao(false, false, None), Situacao::Logado);
        assert_eq!(situacao(false, false, Some(IDLE_SECS)), Situacao::Ocioso);
        assert_eq!(situacao(true, false, Some(0)), Situacao::Bloqueado);
        assert_eq!(situacao(true, true, Some(0)), Situacao::SemUsuario);
        assert!(Situacao::Logado.captura());
        assert!(Situacao::Ocioso.captura());
        assert!(!Situacao::Bloqueado.captura());
        assert!(!Situacao::SemUsuario.captura());
        assert_eq!(Situacao::SemUsuario.as_str(), "sem_usuario");
    }

    #[test]
    fn miniatura_mantem_proporcao() {
        assert_eq!(scaled_size(1920, 1080, 320), (320, 180));
        assert_eq!(scaled_size(2560, 1600, 320), (320, 200));
        assert_eq!(scaled_size(1366, 768, 320), (320, 180));
        assert_eq!(scaled_size(200, 100, 320), (200, 100));
        assert_eq!(scaled_size(0, 0, 320), (1, 1));
    }

    #[test]
    fn bgra_para_rgb() {
        let bgra = [1, 2, 3, 255, 10, 20, 30, 255];
        assert_eq!(bgra_to_rgb(&bgra, 2, 1).unwrap(), vec![3, 2, 1, 30, 20, 10]);
        assert!(bgra_to_rgb(&bgra, 3, 1).is_none());
    }

    #[test]
    fn jpeg_pequeno_e_valido() {
        let (w, h) = scaled_size(1920, 1080, 320);
        // Ruido: o pior caso para o tamanho do JPEG.
        let mut seed: u32 = 7;
        let rgb: Vec<u8> = (0..w * h * 3)
            .map(|_| {
                seed = seed.wrapping_mul(1_103_515_245).wrapping_add(12_345);
                (seed >> 16) as u8
            })
            .collect();
        let jpeg = encode_jpeg(&rgb, w, h, DEFAULT_QUALITY).unwrap();
        assert!(jpeg.len() <= MAX_JPEG_BYTES, "{}", jpeg.len());
        assert_eq!(&jpeg[..3], &[0xff, 0xd8, 0xff]);
        assert_eq!(&jpeg[jpeg.len() - 2..], &[0xff, 0xd9]);
        let decoded = image::load_from_memory(&jpeg).unwrap();
        assert_eq!((decoded.width(), decoded.height()), (w, h));

        // Tela comum (gradiente): bem menor que o limite.
        let suave: Vec<u8> = (0..w * h).flat_map(|i| [(i % 256) as u8, 120, 200]).collect();
        let jpeg = encode_jpeg(&suave, w, h, DEFAULT_QUALITY).unwrap();
        assert!(jpeg.len() < 20_000, "{}", jpeg.len());
        assert!(encode_jpeg(&suave, w + 1, h, 50).is_err());
    }

    #[test]
    fn url_de_resposta_nunca_http_aberto() {
        assert_eq!(
            response_url("http://rustdesk.globalpac.com.br:21114/api/heartbeat").as_deref(),
            Some("https://rustdesk.globalpac.com.br/api/remoto/previa/resposta")
        );
        assert_eq!(
            response_url("https://rustdesk.globalpac.com.br/api/heartbeat").as_deref(),
            Some("https://rustdesk.globalpac.com.br/api/remoto/previa/resposta")
        );
        assert_eq!(
            response_url("http://127.0.0.1:21114/api/heartbeat").as_deref(),
            Some("http://127.0.0.1:21114/api/remoto/previa/resposta")
        );
        assert_eq!(
            response_url("http://192.168.0.10:21114/api/heartbeat").as_deref(),
            Some("http://192.168.0.10:21114/api/remoto/previa/resposta")
        );
        assert_eq!(
            response_url("http://172.40.0.10:21114/api/heartbeat").as_deref(),
            Some("https://172.40.0.10/api/remoto/previa/resposta")
        );
        assert_eq!(
            response_url("http://10.evil.com:21114/api/heartbeat").as_deref(),
            Some("https://10.evil.com/api/remoto/previa/resposta")
        );
        assert!(response_url("http://a@b/api/heartbeat").is_none());
        assert!(response_url("ftp://x/api/heartbeat").is_none());
        assert!(response_url("http://x/api/sysinfo").is_none());
        assert!(response_url("http:///api/heartbeat").is_none());
    }
}
