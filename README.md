# Raweditor

Raweditor on iPhone-raakakuvaeditorin MVP, joka on tehty SwiftUI:lla ja Core Imagella.

## Ominaisuudet

- Kuvan valinta iPhonen Kuvien-kirjastosta
- RAW-tiedoston luku Core Imagen tukemissa formaateissa
- darktablen valotus- ja mustapistealgoritmi
- lämpötila, sävy, kontrasti, värit, terävöitys ja kierto
- alkuperäisen kuvan vertailu
- muokatun kuvan tallennus Kuvien-sovellukseen

## Avaa Xcodessa

1. Asenna macOS:lle Xcode 16 tai uudempi.
2. Avaa `Raweditor.xcodeproj`.
3. Valitse allekirjoitustiimi ja aja sovellus simulaattorissa tai iPhonessa.

## RAW-tuki

MVP käyttää iOS:n Core Image -rajapintaa. Se tukee formaatteja, jotka laite osaa lukea. Kaikkia kameran RAW-formaatteja varten tarvitaan LibRaw-integraatio; darktable käyttää LibRaw- ja rawspeed-kirjastoja. Jos Core Image ei lue tiedostoa, sovellus avaa iOS:n tuottaman esikatselukuvan.

## darktable

Valotuksen laskenta on johdettu darktablen `src/iop/exposure.c`-tiedostosta. Terävöitys perustuu darktablen USM-periaatteisiin ja käyttää Core Imagen `CISharpenLuminance`-suodatinta. darktable on lisensoitu GPL-3.0-or-later -lisenssillä. Katso `LICENSE` ja `THIRD_PARTY_NOTICES.md`.
