# Session15: Rytterkandidat og motorvalidering

## Status

Kandidaten `(X=−0,5, Y=−1,25, Z=−3,6)` er den bedste af 64 diskrete alternativer efter de fastlagte strenge kriterier. Den reducerer den lokale sædeafstand og kollisionstallet uden nye knoglepar eller forværring i nogen stilling. Den funktionelle validering i den faktiske motor er bestået. Det efterfølgende [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) har accepteret den afgrænsede synlige kontakt, og produktionsforskydningen er nu ændret til kandidaten. Den oprindelige søgning og det første visuelle checkpoint bevares nedenfor som historik.

Kandidaten er ikke kollisionsfri. Resterende kollisioner mellem spillerens `Elyra_Left`/`Elyra_Right` og dragens `tail1` forbliver et separat, åbent problem.

## Kandidatsøgning

Søgningen bruger spillerens `sit_mount`-stilling i billede 484 og hele trekantgeometrien for spiller og drage under gang samt flyvebilleder 0–20. De strenge kriterier er:

- Ingen nye knoglepar i nogen stilling.
- Ikke flere kolliderede fladepar i nogen stilling end basislinjen.
- Ingen kollision under gang.
- Mindre sædeafstand end basislinjen.

Søgningen er diskret og beviser ikke et globalt optimum. Intervaller, råresultaternes kontrollsummer og ændringen pr. stilling findes i [kandidatmanifestet](session15-rytter-kandidater.json) med SHA-256 `287d46864fdfcd71de4fd350f1aeb8d7e292cec721671eac8c8338f7483621fe`.

| Måling | Basislinje `(0, 0, −3,6)` | Valgt kandidat `(−0,5, −1,25, −3,6)` |
| --- | ---: | ---: |
| Sædeafstand | 0,050405845 blokke | 0,011153858 blokke |
| Kolliderede fladepar samlet | 1.686 | 766 |
| Nye knoglepar | 0 | 0 |
| Forværrede stillinger | 0 | 0 |
| Løste knoglepar | 0 | 60 |
| Flyvestillinger med resterende kollision | 21 | 21 |
| Kollision under gang | 0 | 0 |

Fire kandidater opfylder alle strenge kriterier:

| X | Y | Z | Sædeafstand i blokke | Kolliderede fladepar |
| ---: | ---: | ---: | ---: | ---: |
| **−0,5** | **−1,25** | **−3,6** | **0,011153858** | **766** |
| −0,75 | −1,25 | −3,6 | 0,011919789 | 714 |
| 0,25 | −1,25 | −3,6 | 0,013999371 | 870 |
| −0,25 | −1,25 | −3,6 | 0,014872046 | 772 |

Den valgte kandidat har den mindste sædeafstand blandt de strenge alternativer. Den mandlige og kvindelige spillermodel giver samme sædeafstand og kollisionstal, og den kvindelige model har heller ingen nye knoglepar eller lokale forværringer.

## Funktionel motorvalidering

Valideringen brugte en midlertidig kopi under bevisidentifikation `dragemod-motor-D6Dlle`; produktionsgrenen blev ikke redigeret.

- 41 Lua-afprøvninger bestod med kandidatens fulde XYZ-tupel.
- Begge VoxeLibre-integrationssessioner bestod med automatisk klient, montering, ridning og afstigning.
- Klientloggene havde ingen fejl ved indlæsning af net.
- Ankermarkørerne bekræftede position `(−0,5, −1,25, −3,5999999046326)`, rotation `(−90, 0, 0)` og spillerens nuleoffset under gang samt flyvebilleder 0, 5 og 15. Animationshastigheden var 0 i alle fire stillinger.

Den funktionelle motorvalidering beviser, at motoren accepterer og bevarer kandidatens vedhæftning. Den beviser ikke i sig selv visuel sædekontakt.

## Visuel kontrol og stopregel

Observatøren stod på den modsatte side i `(−25, 81.375, 0)` med horisontal vinkel `−1,571`, vertikal vinkel `−0,160` og diagnostisk FOV-multiplikator 1,5. Vindues-PID svarede til observatørens klient-PID.

Der blev brugt ét [kontaktark](session15-kandidat-kontaktark.png) og to [detaljer i original opløsning for billede 5](session15-kandidat-frame05.png) og [billede 15](session15-kandidat-frame15.png). Rytteren er synlig, men navneskiltet `visual` og VoxeLibres selvstændige sigtekorn okkluderer stadig kontaktområdet. En konstant visuel kontaktflade er derfor ikke dokumenteret.

Første opsætningsforsøg stoppede efter 60 sekunder; klienten nåede først join efter 71 sekunder og havde pakkekvoter under den initiale overførsel. Andet forsøg hævede beredskabstidsgrænsen til 240 sekunder og gennemførte optagelserne. Tidlige pakkekvoter ligger før observatørberedskab; billedsekvensen startede først efter `DRAGEMOD_OBSERVER_READY`.

Begge tilladte opsætningsforsøg er brugt, og billedrammen på ét kontaktark plus to detaljer er opbrugt. Der er ikke foretaget et tredje forsøg eller yderligere udsnit i dette checkpoint.

Kilden til okklusionen er identificeret uden ny optagelse:

- Sigtekornet er et selvstændigt HUD-element, som kan skjules med `mcl_playerplus.crosshair.set_hidden`.
- Klientindstillingen `show_nametag_backgrounds` kan deaktivere navneskiltets baggrund.
- Et nyt checkpoint kan gentage tekst- og baggrundsalpha samt skjule sigtekornet før hver optagelse og logge de faktiske egenskaber.

## Bevisopbevaring

De fire originale PNG-filer og relevante logge er bevaret under `dragemod-motor-D6Dlle/evidence` med mappeadgang 700 og filadgang 600. Adgangskoder er ikke kopieret. Integrationen og det kasserede første forsøg opbevares i separate undermapper.

De afledte billeders SHA-256-værdier:

- Kontaktark: `f0f00995be65de90def1fd6742bc2c400a669acf4b1e89dfedaae1c674fba110`.
- Detalje 5: `8f32987943debe5b8c632c9850cdb5ecd88dfad09f3db4c10b1af72bce713c47`.
- Detalje 15: `bf11c931db409d97564cab3bcda735b7601d88e5aa6760ea0bf52fbda18da7e7`.

## Næste handling

Det [andet visuelle checkpoint](session15-rytter-kandidat2-status.md) brugte et ikke-tomt navneskilt med ét mellemrum, alpha 0, `show_nametag_backgrounds = false` og `mcl_playerplus.crosshair.set_hidden` før hver optagelse. De loggede egenskaber bekræftede `blank.png` og fravær af synlig okklusion. Den afgrænsede visuelle accept er derfor afklaret, og produktionsforskydningen er ændret.

Destinationsrelease `session15-rytter-v1` er fastlåst til commit `f5b7ab65274aa72c47f79c0b9124bd001d19905d`. De resterende halekollisioner, vingeobservationerne, de terrestriske stillinger og destinationsvalideringen udvides ikke i dette arbejde.
