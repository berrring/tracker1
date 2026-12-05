const trackerTileSource = 'https://tiles.openfreemap.org/backup_planet';

// Vector tiles and fonts are served by OpenFreeMap.
const trackerMapStyle =
    r'''{
  "version": 8,
  "name": "Salvus Midnight Teal",
  "sources": {
    "openmaptiles": {
      "type": "vector",
      "url": "''' +
    trackerTileSource +
    r'''"
    }
  },
  "glyphs": "https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf",
  "layers": [
    {"id":"ground","type":"background","paint":{"background-color":"#102326"}},
    {"id":"landcover","type":"fill","source":"openmaptiles","source-layer":"landcover","paint":{"fill-color":"#19312F"}},
    {"id":"parks","type":"fill","source":"openmaptiles","source-layer":"park","paint":{"fill-color":"#1B3430"}},
    {"id":"water","type":"fill","source":"openmaptiles","source-layer":"water","paint":{"fill-color":"#0C1A21"}},
    {"id":"streams","type":"line","source":"openmaptiles","source-layer":"waterway","paint":{"line-color":"#274650","line-width":1}},
    {"id":"buildings","type":"fill","source":"openmaptiles","source-layer":"building","minzoom":13,"paint":{"fill-color":"#203337","fill-outline-color":"#2A3F43"}},
    {"id":"streets","type":"line","source":"openmaptiles","source-layer":"transportation","minzoom":9,
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary","rail","transit","ferry"],false,true],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#344B50","line-width":["interpolate",["linear"],["zoom"],9,0.3,14,1.05,18,3.6]}},
    {"id":"main-roads","type":"line","source":"openmaptiles","source-layer":"transportation",
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary"],true,false],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#698080","line-width":["interpolate",["linear"],["zoom"],4,0.35,12,1.55,17,5.6]}},
    {"id":"street-names","type":"symbol","source":"openmaptiles","source-layer":"transportation_name","minzoom":14,
      "layout":{"symbol-placement":"line","text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":11},
      "paint":{"text-color":"#ABBDBD","text-halo-color":"#102326","text-halo-width":1}},
    {"id":"place-names","type":"symbol","source":"openmaptiles","source-layer":"place",
      "layout":{"text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":["interpolate",["linear"],["zoom"],4,10,16,14],"text-max-width":9},
      "paint":{"text-color":"#EDF5F4","text-halo-color":"#102326","text-halo-width":1.4}}
  ]
}''';

const trackerLightMapStyle =
    r'''{
  "version": 8,
  "name": "Salvus Daylight",
  "sources": {
    "openmaptiles": {
      "type": "vector",
      "url": "''' +
    trackerTileSource +
    r'''"
    }
  },
  "glyphs": "https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf",
  "layers": [
    {"id":"ground","type":"background","paint":{"background-color":"#eef3f2"}},
    {"id":"landcover","type":"fill","source":"openmaptiles","source-layer":"landcover","paint":{"fill-color":"#dce8e2"}},
    {"id":"parks","type":"fill","source":"openmaptiles","source-layer":"park","paint":{"fill-color":"#cde1d2"}},
    {"id":"water","type":"fill","source":"openmaptiles","source-layer":"water","paint":{"fill-color":"#b5d9e1"}},
    {"id":"streams","type":"line","source":"openmaptiles","source-layer":"waterway","paint":{"line-color":"#78adba","line-width":1}},
    {"id":"buildings","type":"fill","source":"openmaptiles","source-layer":"building","minzoom":13,"paint":{"fill-color":"#d3dfdd","fill-outline-color":"#b6c9c6"}},
    {"id":"streets","type":"line","source":"openmaptiles","source-layer":"transportation","minzoom":9,
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary","rail","transit","ferry"],false,true],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#baccc9","line-width":["interpolate",["linear"],["zoom"],9,0.3,14,1.05,18,3.6]}},
    {"id":"main-roads","type":"line","source":"openmaptiles","source-layer":"transportation",
      "filter":["match",["get","class"],["motorway","trunk","primary","secondary"],true,false],
      "layout":{"line-cap":"round","line-join":"round"},
      "paint":{"line-color":"#718f8b","line-width":["interpolate",["linear"],["zoom"],4,0.35,12,1.55,17,5.6]}},
    {"id":"street-names","type":"symbol","source":"openmaptiles","source-layer":"transportation_name","minzoom":14,
      "layout":{"symbol-placement":"line","text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":11},
      "paint":{"text-color":"#455a59","text-halo-color":"#eef3f2","text-halo-width":1}},
    {"id":"place-names","type":"symbol","source":"openmaptiles","source-layer":"place",
      "layout":{"text-field":["coalesce",["get","name"],["get","name:en"],""],"text-font":["Noto Sans Regular"],"text-size":["interpolate",["linear"],["zoom"],4,10,16,14],"text-max-width":9},
      "paint":{"text-color":"#172f32","text-halo-color":"#eef3f2","text-halo-width":1.4}}
  ]
}''';
