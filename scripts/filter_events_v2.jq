# Filter fuer Veranstaltungen Luebeck (Region 13)
# Aufruf: jq --argjson days 7 --arg now ISO8601 -f filter_events_v2.jq quelle1.json quelle2.json
# Zeitfenster: heute bis heute+days

def cats: [.categories[]? | .id];
def kultur: [68, 187, 7, 91, 302];
def kirche: [113, 114, 69, 52];
def ignoriert: [122, 121];

def start_of: (.startDate // .dateStart // .start // .eventSchedule[0].startDate // null);
def end_of: (.endDate // .dateEnd // .end // .eventSchedule[0].endDate // null);

($now | fromdateiso8601) as $t0
| ($t0 + ($days * 86400)) as $t1

| [ .[]?
    | select((.location.regions // [] | map(.id) | index(13)) != null)
    | (cats) as $c
    | select( (($c | map(select(. as $x | kirche | index($x))) | length) == 0)
              or (($c | map(select(. as $x | kultur | index($x))) | length) > 0) )
    | {
        id: (.id // .identifier // null),
        title: (.title.de // .name // null),
        description: (.description.de // .description // null),
        start: start_of,
        end: end_of,
        location: {
          name: (.location.name // null),
          street: (.location.geoInfo.street // null),
          zip: (.location.geoInfo.zip // null),
          city: (.location.geoInfo.city // null)
        },
        categories: [ .categories[]? | select(.id as $i | ignoriert | index($i) | not) | {id: .id, name: .i18nName.de} ],
        url: (.url // .sameAs // null)
      }
    | select(.start != null)
    | select((.start | sub("\\+.*$"; "Z") | sub("\\.[0-9]+"; "") | fromdateiso8601? // 0) <= $t1)
    | select(((.end // .start) | sub("\\+.*$"; "Z") | sub("\\.[0-9]+"; "") | fromdateiso8601? // 0) >= $t0)
  ]
| unique_by(.id)
| sort_by(.start)
