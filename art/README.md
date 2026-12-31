# Drawings

## At the top of the page

Pen drawings for Hubert's `page-drawing`, chosen by `page-drawing` in
`(my settings)`. Both are details of etchings from the open collection of
the Cleveland Museum of Art (CC0).

| Name | Etching |
|---|---|
| `village` | Augustin Hirschvogel, [River Landscape with Three Bare Willow Trees](https://clevelandart.org/art/1953.157), 1546 |
| `cottage` | Rembrandt van Rijn, [Landscape with a Cottage and Hay Barn](https://clevelandart.org/art/1968.37), 1641 |

One of your own, from a scan (needs ImageMagick):

```sh
tools/ink-drawing.sh scan.jpg 2330x760+365+640 mine   # WIDTHxHEIGHT+X+Y of the scan
```

## Behind the windows

`arkona` is Caspar David Friedrich's sepia [View of Arkona with Rising
Moon](https://commons.wikimedia.org/wiki/File:Caspar_David_Friedrich_-_Blick_auf_Arkona_mit_aufgehendem_Mond.jpg)
(public domain), for a flavour with a `wallpaper`; none of schemium's has
one. `arkona-catppuccin` is the same in that flavour's colours:

```sh
tools/tint-drawing.sh arkona arkona-mine '#101418' '#2c343d' '#b07a3c' '#f3e6d0'
```
