//! The optional Plus dashboard reads a bounded local snapshot on request.
//! It is display-only: no network, credentials, logs, or writes.

use std::fs::File;
use std::io::Read;
use serde::Deserialize;

const LIMIT: usize = 16 * 1024;
const MOST: usize = 4;

#[derive(Clone, Debug, Deserialize, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct Snapshot {
    pub title: String,
    pub updated_at: String,
    pub metrics: Vec<Metric>,
}

#[derive(Clone, Debug, Deserialize, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct Metric {
    pub label: String,
    pub value: Option<String>,
}

fn valid_text(s: &str, max: usize) -> bool {
    !s.trim().is_empty() && s.chars().count() <= max && !s.chars().any(char::is_control)
}

pub fn parse(bytes: &[u8]) -> Option<Snapshot> {
    if bytes.len() > LIMIT { return None; }
    let data: Snapshot = serde_json::from_slice(bytes.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(bytes)).ok()?;
    if !valid_text(&data.title, 64)
        || !valid_text(&data.updated_at, 40)
        || chrono::DateTime::parse_from_rfc3339(&data.updated_at).is_err()
        || data.metrics.is_empty() || data.metrics.len() > MOST
        || data.metrics.iter().any(|m| !valid_text(&m.label, 48)
            || m.value.as_ref().is_some_and(|v| !valid_text(v, 48)))
    {
        return None;
    }
    Some(data)
}

pub fn fetch(request: u64, tx: crate::events::EventSender) {
    crate::net::spawn("plus-dashboard", move || {
        let data = (|| -> Option<Snapshot> {
            let file = File::open(crate::config::data_dir().join("dashboard.json")).ok()?;
            let mut bytes = Vec::new();
            file.take((LIMIT + 1) as u64).read_to_end(&mut bytes).ok()?;
            parse(&bytes)
        })();
        tx.send(crate::events::AppEvent::PlusDashboard { request, data });
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    const EXAMPLE: &[u8] = br#"{"title":"Performance","updated_at":"2026-12-31T09:00:00+07:00","metrics":[{"label":"Orders","value":null},{"label":"Revenue","value":"1,234"}]}"#;

    #[test]
    fn missing_values_are_not_turned_into_zero() {
        let s = parse(EXAMPLE).unwrap();
        assert_eq!(s.metrics[0].value, None);
        assert_eq!(s.metrics[1].value.as_deref(), Some("1,234"));
    }

    #[test]
    fn malformed_or_large_snapshots_are_refused() {
        assert!(parse(b"not JSON").is_none());
        assert!(parse(&vec![b' '; LIMIT + 1]).is_none());
        assert!(parse(br#"{"title":"X","updated_at":"not a date","metrics":[{"label":"A","value":"1"}]}"#).is_none());
        assert!(parse(br#"{"title":"X","updated_at":"2026-01-01T00:00:00Z","metrics":[]}"#).is_none());
    }
}
