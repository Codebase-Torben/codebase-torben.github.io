# Filter fuer Veranstaltungen Luebeck (Region 13), Zeitfenster 7 Tage, ohne Bilder.
# Eingabe: zwei Quelldateien (jq -s). Container: Array, @graph oder events.
# Hinweis: Feldnamen folgen dem Format von events.json; bei abweichender
# Struktur der Quellen wird dieser Filter nach dem ersten Lauf angepasst.

def container:
  if type == "array" then .
  elif type == "object" and has("@graph") then .["@graph"]
  elif type == "object" and has("events") then .events
  else [] end;

def cats: [(.categories // .category // [])[] | (if type == "object" then (.id // .identifier // empty) else . end) | tonumber? ];

def church: [113, 114, 69, 52];
def culture: [68, 187, 7, 91, 302];

def excluded:
  (cats) as $c
  | (($c | any(. as $x | church | index($x))) and (($c | any(. as $x | culture | index($x))) | not));

def group:
  (cats) as $c
  | if ($c | any(. == 91 or . == 7)) then "Konzert & Musik"
    elif ($c | any(. == 302)) then "Theater & Show"
    elif ($c | any(. == 68 or . == 187)) then "Kunst & Kultur"
    else "Diverses" end;

($now | fromdateiso8601) as $start
| ($start + 7 * 86400) as $end
| {
    generated: $now,
    license: "CC BY 4.0",
    sources: [
      "https://opendata.schleswig-holstein.de/dataset/a7a32f11-6249-463b-aa28-bb6b229c2d8a",
      "https://opendata.schleswig-holstein.de/dataset/37ce8a8f-abe7-4db4-ba08-5cf6dc659188"
    ],
    events: (
      [ .[] | container | .[] ]
      | map(select(excluded | not))
      | map({
          id: (.id // .["@id"] // null),
          title: (.title // .name // null),
          description: (.description // .shortDescription // null),
          start: (.start // .startDate // null),
          end: (.end // .endDate // null),
          location: (.location // .place // null),
          city: (.city // null),
          url: (.url // .link // null),
          organizer: (.organizer // null),
          group: group
        })
      | map(select(.title != null))
      | unique_by(.id // .title + (.start // ""))
    )
  }
