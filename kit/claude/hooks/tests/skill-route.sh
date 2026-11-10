# Sourced by test-hooks.sh.
expect_out skill-route.sh says "a phrase from the skill" 'debugging' "$(sr 'why is this failing on my page')"
expect_out skill-route.sh says "names the film skill" 'study-a-film' "$(sr 'can you look at the pacing and framing of these shots')"
expect_out skill-route.sh quiet "nothing fits" 'Skills that may' "$(sr 'what time is lunch at the village today')"
expect_out skill-route.sh quiet "too short" 'Skills that may' "$(sr 'bug')"
expect_out skill-route.sh quiet "a loaded skill isn't named again" 'debugging' "$(sr 'why is this failing on my page' sh)"
