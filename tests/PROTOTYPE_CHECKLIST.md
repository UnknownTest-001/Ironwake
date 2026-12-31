# Coastal Outpost — Manual Smoke Test

Run the project in Godot 4.x and check:

1. The title screen opens without script errors.
2. Starting a 2D life creates a random origin and shows the coastal outpost.
3. Starting a 3D life creates a random origin and shows the same world concepts.
4. WASD and arrow keys move the character.
5. Space attacks the dockside scavenger when close enough.
6. The scavenger can be defeated and contributes one scrap.
7. E near the supply crate adds timber and scrap once.
8. E near the workbench consumes 2 timber + 2 scrap and adds one hand-cranked winch.
9. E near the skiff boards it; movement then moves the skiff. E again disembarks.
10. Health reaching zero archives the character and returns to the title screen.
11. Relaunching the game does not restore the dead character.
12. A new life receives a new random starting origin.
13. Switching between 2D and 3D while a life is alive preserves the same character and inventory.

This is a manual smoke-test list, not a claim that automated tests have already run.

14. The language database loads all five definitions from `data/languages/manifest.json`.
15. `LanguageDB.lookup_word("tavren", "ta")` returns the Tavren ship entry.
16. `GameState.learn_language_word("keldic", "dal")` records the word once and advances its language stage when thresholds are reached.
17. The Sova writing sheet contains all 25 core syllabary signs.

18. Confirm two consecutive fresh lives can start at different origin sites.
19. Confirm each origin's starter inventory matches the origin kit table.
20. Confirm the bottom HUD explains the current control set in both render modes.
