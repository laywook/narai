# Bundled fonts

All are from [Google Fonts](https://github.com/google/fonts/tree/main/ofl) under
the SIL Open Font License 1.1 in [`OFL.txt`](OFL.txt). All are made with
`pyftsubset` from [fonttools](https://github.com/fonttools/fonttools).
`KleeOne-Regular.ttf` keeps every character, but not the hinting, the vertical
writing features or the alternate glyphs the app never asks for. The others keep
only the characters the app needs:

```sh
LATIN='U+0020-007E,U+00A0-00FF,U+0131,U+0152-0153,U+2010-2015,U+2018-201F,U+2022,U+2026,U+2030,U+20AC,U+2122,U+2190-2193'
pyftsubset ZenKakuGothicNew-Medium.ttf --unicodes="$LATIN" --layout-features=kern --output-file=ZenKakuGothicNew-Medium-Latin.ttf
pyftsubset ZenKakuGothicNew-Bold.ttf --unicodes="$LATIN" --layout-features=kern --output-file=ZenKakuGothicNew-Bold-Latin.ttf
pyftsubset KleeOne-Regular.ttf --unicodes='*' --no-hinting --layout-features+=halt,palt --layout-features-=valt,vert,vhal,vkrn,vpal,vrt2 --notdef-outline --name-IDs='*' --name-languages='*' --output-file=KleeOne-Regular-unhinted.ttf
pyftsubset KleeOne-SemiBold.ttf --text='0123456789/' --output-file=KleeOne-SemiBold-Score.ttf
pyftsubset BIZUDMincho-Bold.ttf --text='習' --output-file=BIZUDMincho-Bold-Seal.ttf
pyftsubset ZenOldMincho-Regular.ttf --text='ならい習い友達環境概念木漏れ日積ん読' --output-file=ZenOldMincho-Regular-Intro.ttf
```

`KleeOne-Regular-unhinted.ttf` is bundled under the original name,
`KleeOne-Regular.ttf`.

Japanese shown before the dictionary's Mincho has downloaded must be in
`ZenOldMincho-Regular-Intro.ttf`; add its characters there first.
