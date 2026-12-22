# Filter fuer Veranstaltungen Luebeck (Region 13)
# Aufruf: jq --argjson days 7 --arg now ISO8601 -f filter_events_v2.jq all.json
# Zeitfenster: heute bis heute+days (Termine aus .eventDates[].date, Format YYYY-MM-DD)

def kultur: [68, 187, 7, 91, 302];
def kirche: [113, 114, 69, 52];
def ignoriert: [122, 121];
def hasany($list): any(.[]; IN($list[]));
# url: String bleibt; I18n-Objekt -> de, en, sonst erster String-Wert (ohne _-Metafelder); sonst null
def plainurl:
  if type == "string" then .
  elif type == "object" then (.de // .en // ([to_entries[] | select(.key | startswith("_") | not) | .value | select(type == "string")][0] // null))
  else null end;

($now | fromdateiso8601) as $t0
| ($t0 | strftime("%Y-%m-%d")) as $d0
| (($t0 + ($days * 86400)) | strftime("%Y-%m-%d")) as $d1

| [ .[]?
    | select(any(.location.regions[]?; .id == 13))
    | select(.cancelled != true)
    | ([.categories[]? | .id]) as $c
    | select((($c | hasany(kirche)) | not) or ($c | hasany(kultur)))
    | ([.eventDates[]? | select((.date // "") >= $d0 and (.date // "") <= $d1)]
       | sort_by(.date, (.startTime // ""))) as $dates
    | select(($dates | length) > 0)
    | {
        id: .id,
        title: (.title.de // null),
        description: (.shortDescription.de // null),
        start: ($dates[0] | .date + (if .startTime then "T" + .startTime else "" end)),
        end: ($dates[-1].date),
        dates: [ $dates[] | {date, startTime} ],
        location: {
          name: (.location.name // null),
          street: (.location.geoInfo.street // .geoInfo.street // null),
          zip: (.location.geoInfo.zipcode // .geoInfo.zipcode // null),
          city: (.location.geoInfo.city // .geoInfo.city // null)
        },
        categories: [ .categories[]? | select(.id as $i | ignoriert | index($i) | not) | {id: .id, name: .i18nName.de} ],
        url: ((.link // .canonicalUrl // null) | plainurl)
      }
  ]
| unique_by(.id)
| sort_by(.start)
