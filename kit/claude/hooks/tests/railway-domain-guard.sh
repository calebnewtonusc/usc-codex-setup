# Sourced by test-hooks.sh.
rd() { jq -n --arg c "$1" --arg o "$2" '{tool_name:"Bash",tool_input:{command:$c},tool_response:{stdout:$o,stderr:""}}'; }
expect_out railway-domain-guard.sh says "a generated name came back" 'clean name' "$(rd 'railway domain' 'https://web-production-331de.up.railway.app')"
expect_out railway-domain-guard.sh says "string output too" 'clean name' "$(jq -n '{tool_name:"Bash",tool_input:{command:"railway up"},tool_response:"web-production-331de.up.railway.app"}')"
expect_out railway-domain-guard.sh quiet "a clean name" 'clean name' "$(rd 'railway domain' 'https://sam-films.up.railway.app')"
expect_out railway-domain-guard.sh quiet "just reading an old address" 'clean name' "$(rd 'curl https://web-production-331de.up.railway.app' 'web-production-331de.up.railway.app')"
expect railway-domain-guard.sh allow "never blocks" "$(rd 'railway domain' 'https://web-production-331de.up.railway.app')"
