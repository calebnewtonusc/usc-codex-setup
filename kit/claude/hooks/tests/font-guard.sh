# Sourced by test-hooks.sh.
dw() { jq -n --arg f "$1" --arg c "$2" --arg s "${3:-sess}" --arg t "${4:-}" '{tool_name:"Write",session_id:$s,transcript_path:$t,tool_input:{file_path:$f,content:$c}}'; }
# font-guard.sh, against a fake asset catalog holding one font this Mac doesn't have.
FA="$TMP/fonts"; mkdir -p "$FA"
cat >"$FA/catalog.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>Assets</key><array><dict><key>__RelativePath</key><string>x/abc.asset</string><key>FontInfo4</key><array><dict><key>FontFamilyName</key><string>Zzqfake Script</string></dict></array></dict></array></dict></plist>
XML
export FONT_ASSETS_DIR="$FA" FONT_CHECK_CACHE="$TMP/font-cache.json"
expect font-guard.sh block "a downloadable font asked for in CSS" "$(dw /p/a.css 'h1 { font-family: "Zzqfake Script"; }')"
expect font-guard.sh allow "font-ok lets one through" "$(dw /p/a.css '/* font-ok: */ h1 { font-family: "Zzqfake Script"; }')"
expect font-guard.sh allow "prose mentioning a typeface" "$(dw /p/a.md 'The font Zzqfake Script is lovely.')"
expect font-guard.sh allow "a name nobody asked for as a font" "$(dw /p/a.css 'h1 { color: red; } /* Zzqfake Script */')"
expect font-guard.sh allow "Bash with no font in it" "$(jq -n '{tool_name:"Bash",tool_input:{command:"ls"}}')"
expect font-guard.sh block "Bash asking for it" "$(jq -n '{tool_name:"Bash",tool_input:{command:"python3 -c \"font=\\\"Zzqfake Script\\\"\""}}')"
unset FONT_ASSETS_DIR FONT_CHECK_CACHE

