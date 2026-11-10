# Sourced by test-hooks.sh.
expect_out coursework-context.sh quiet "no coursework command" 'deadlines' '{}'
printf '#!/bin/bash\necho %s\n' "'{\"overdue\":[{\"course\":\"CTPR 290\",\"name\":\"Shot list\",\"date\":\"2026-11-01\"}],\"upcoming\":[{\"course\":\"CTIN\",\"name\":\"Reading\",\"date\":\"2026-11-09\"}]}'" >"$CX/coursework"; chmod +x "$CX/coursework"
CX_OLD="$PATH"; PATH="$CX:$PATH"
expect_out coursework-context.sh says "overdue comes through" 'OVERDUE: CTPR 290 Shot list' '{}'
expect_out coursework-context.sh says "upcoming comes through" 'CTIN Reading due 2026-11-09' '{}'
printf '#!/bin/bash\necho %s\n' "'{\"overdue\":[],\"upcoming\":[]}'" >"$CX/coursework"
expect_out coursework-context.sh quiet "nothing due" 'deadlines' '{}'
printf '#!/bin/bash\necho not json\n' >"$CX/coursework"
expect_out coursework-context.sh quiet "a broken ledger" 'deadlines' '{}'
PATH="$CX_OLD"
