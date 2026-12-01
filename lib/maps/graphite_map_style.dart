// Vector tiles and fonts are served by OpenFreeMap.
const graphiteMapStyle = r'''{
  "version": 8,
  "name": "SafeTrack Graphite Blue",
  "sources": {
    "openmaptiles": {
      "type": "vector",
      "url": "https://tiles.openfreemap.org/backup_planet"
    }
  },
  "glyphs": "https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf",
  "layers": [
    {"id":"ground","type":"background","paint":{"background-color":"#141F33"}},
    {"id":"landcover","type":"fill","source":"openmaptiles","source-layer":"landcover","paint":{"fill-color":"#1B3043"}},
    {"id":"parks","type":"fill","source":"openmaptiles","source-layer":"park","paint":{"fill-color":"#1E3546"}},
    {"id":"water","type":"fill","source":"openmaptiles","source-layer":"water","paint":{"fill-color":"#101C31"}},
    {"id":"streams","type":"line","source":"openmaptiles","source-layer":"waterway","paint":{"line-color":"#233C5C","line-width":1}},
    {"id":"buildings","type":"fill","source":"openmaptiles","source-layer":"building","minzoom":13,"paint":{"fill-color":"#25364F","fill-outline-color":"#2C3D58"}},
    {"id":"streets","type":"line","source":"openmaptiles","source-layer":"transportation","minzoom":9,
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary","rail","transit","ferry"],false,true],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#344660","line-width":["interpolate",["linear"],["zoom"],9,0.3,14,1.3,18,4]}},
    {"id":"main-roads","type":"line","source":"openmaptiles","source-layer":"transportation",
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary"],true,false],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#4B5D7C","line-width":["interpolate",["linear"],["zoom"],4,0.35,12,1.3,17,5]}},
    {"id":"street-names","type":"symbol","source":"openmaptiles","source-layer":"transportation_name","minzoom":13,
      "layout":{"symbol-placement":"line","text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":11},
      "paint":{"text-color":"#AEB8CB","text-halo-color":"#141F33","text-halo-width":1}},
    {"id":"place-names","type":"symbol","source":"openmaptiles","source-layer":"place",
      "layout":{"text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":["interpolate",["linear"],["zoom"],4,10,16,14],"text-max-width":9},
      "paint":{"text-color":"#F2F4FA","text-halo-color":"#141F33","text-halo-width":1.4}}
  ]
}''';
