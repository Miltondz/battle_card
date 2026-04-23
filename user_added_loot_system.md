Added complete loot system with manager, UI, and integration

**Why:** The game needed a loot drop system where cards have a chance to drop loot when played, which can be collected and viewed by the player.

**How to apply:**
1. Created LootManager.gd autoload that handles:
   - Storing loot items with configurable drop chance (30% default)
   - Maximum loot slots (10 default) with FIFO removal when full
   - Signals for loot added/removed/cleared
   - Methods to add, remove, claim, and query loot

2. Created LootDisplay.tscn and LootDisplay.gd that:
   - Shows loot count at top of screen
   - Displays visual icons for each loot item
   - Updates automatically when loot changes

3. Integrated with GameScene by:
   - Adding LootManager to autoload in project.godot
   - Adding LootDisplay instance to GameScene.tscn
   - Modified Card.gd play_card() method to attempt loot drop when card is played

4. The loot system works with existing CardData resources and duplicates them for loot items