# Sourced by test-hooks.sh.
expect chatdb-guard.sh block "text LIKE"                "$(jq -n '{tool_name:"Bash",tool_input:{command:"sqlite3 ~/Library/Messages/chat.db \"select * from message where text like '%film%'\""}}')"
expect chatdb-guard.sh block "m.text ="                 "$(jq -n '{tool_name:"Bash",tool_input:{command:"sqlite3 chat.db \"select 1 from message m where m.text = 'hi'\""}}')"
expect chatdb-guard.sh allow "decodes attributedBody"   "$(jq -n '{tool_name:"Bash",tool_input:{command:"sqlite3 chat.db \"select attributedBody from message where text like '%x%'\""}}')"
expect chatdb-guard.sh allow "a count"                  "$(bash_payload 'sqlite3 chat.db "select count(*) from message"')"
expect chatdb-guard.sh allow "another database"         "$(bash_payload "sqlite3 app.db \"select * from notes where text like 'x'\"")"
