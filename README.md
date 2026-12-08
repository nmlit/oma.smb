# oma.smb

Knapp i Omarchy-baren som fäller ut en liten meny med dina **SMB-shares**.
Väljer du en rad monteras sharen med `gio mount` (om den inte redan är
monterad) och mappen öppnas i **Folio**.

- **Vänsterklick på knappen**: fäller ut menyn direkt under knappen.
- **Vänsterklick på en rad** (eller piltangenter + Retur): monterar och öppnar sharen i Folio.
- **Högerklick på en rad**: öppnar mappen med konfigfilen (`~/.config/oma.smb/`) i Folio.
- Menyn stängs när du väljer något, klickar utanför den eller trycker Esc.
- Hovertext: "SMB-shares". Ikonen har ingen färgändring, samma färg som övriga ikoner.

## Installation

```bash
omarchy plugin add https://github.com/nmlit/oma.smb.git --enable
omarchy-restart-shell
```

Flytta vid behov knappen, t.ex. intill ljudknappen:

```bash
omarchy bar move oma.smb --after oma.ljud
```

Uppdatera:

```bash
omarchy plugin update oma.smb --yes
omarchy-restart-shell
```

## Konfiguration: `~/.config/oma.smb/shares.conf`

Listan ligger **utanför** plugin-mappen, så `omarchy plugin update` skriver
aldrig över den. Saknas filen skapas den första gången från den medföljande
`shares.example.conf`.

```ini
# Kommentar
Safe = smb://10.10.10.50/safe/!Google Drive/Backup/
Shr2 = smb://10.10.10.50/shr2/
```

- En share per rad: `Namn = smb://server/share/valfri/undermapp/`.
- Raderna visas i menyn i samma ordning som i filen.
- Rader som börjar med `#` och tomma rader hoppas över.
- Mellanslag, `!` och andra tecken skrivs som de är. Procentkodning (`%20`) fungerar också.
- Filen läses varje gång menyn öppnas, så ändringar syns direkt utan omstart.
- Snabbaste vägen till filen: högerklicka på en rad i menyn.

## Så fungerar det

`smb.sh` gör jobbet, och allt citeras (inget `eval`):

1. Adressen delas upp i server, share och undermapp och procentavkodas.
2. Finns inte `/run/user/<uid>/gvfs/smb-share:server=X,share=Y` körs
   `gio mount 'smb://server/share/'` och skriptet väntar några sekunder på att
   monteringen dyker upp. UID hämtas med `id -u`.
3. Folio kan inte öppna `smb://`-adresser, så sökvägen översätts till gvfs-sökvägen
   och Folio startas som Super+E gör: `setsid uwsm-app -- folio "<sökväg>"`.

Misslyckas monteringen visas en notis och en rad loggas (`journalctl --user -t oma.smb`).

## Krav

`gio` (gvfs med SMB-stöd), `uwsm-app` och `folio`. Pluginet är helt fristående
och känner inte till några andra plugins.

## IPC

```bash
omarchy-shell -q oma.smb reload   # läs om shares.conf
omarchy-shell -q oma.smb list     # shares som JSON
```

## Licenser

- Kod: MIT, se `LICENSE`.
- Ikon: *folder-network* från [Material Design Icons](https://pictogrammers.com/library/mdi/)
  (@mdi/svg 7.4.47, Pictogrammers Free License / Apache-2.0), se `icons/LICENSE-MDI`.
