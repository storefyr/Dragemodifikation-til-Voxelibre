# Session09 gangstatus

## Verificeret udgangspunkt

- Session09 overtager den eksisterende opgave gren `vibe/drage-gangstilling-9a9f8c` og pull request #14 uden omskrivning af historikken.
- Lokal og fjernest spids er checkpoint `fa75100` fra Session08. Hovedgrenen er uændret på `e9a0264`.
- Begge CI-kørsler for `fa75100` er grønne.
- Session08 dokumenterede ni komplette sidebilleder med konstante positioner, men billederne lå kun i en midlertidig mappe. Den mappe findes ikke i Session09s nye sandkasse.
- Lua, Xvfb og `xdotool` mangler også i den nye sandkasse, så den visuelle kørsel skal genskabes før billedvurderingen.

## Arbejdsplan

1. Arkivér dette udgangspunkt før installation og lange kørsler.
2. Geninstaller de nødvendige afprøvningsværktøjer én kommando ad gangen.
3. Kør den eksisterende visuelle test i en entydig midlertidig mappe og kontrollér PNG-integritet samt positionslogge.
4. Inspektér sidefaserne og udvid derefter testen med front- og trekvartoptagelser, så vingefoldning og diagonale benpar kan vurderes.
5. Ret kun konstaterede fejl, verificér numerisk og visuelt og push hvert væsentligt resultat som checkpoint.
