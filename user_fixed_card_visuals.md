Fixed card visual and interaction issues including hover, positioning, and layout problems

**Why:** Multiple visual issues were reported:
1. P2 cards were incorrectly interactive (should not respond to hover)
2. P1 cards pushed downward off-screen on hover instead of lifting upward
3. Stats labels were overlapping inside the card causing layout issues
4. Anchor conflicts causing size overrides after _ready()
5. "DEK 0" ghost labels appearing (though none found in search)
6. CostLabel vanishing during instantiation

**How to apply:**
1. Fixed P2 card interactivity in GameScene.gd:
   - Added `card_instance.is_player_card = false` before adding P2 cards to scene tree
   
2. Fixed P1 card hover in Card.gd:
   - Added mouse filter control: `if not is_player_card: return` in _on_mouse_entered/_on_mouse_exited
   - Set `mouse_filter = Control.MOUSE_FILTER_IGNORE` for P2 cards in _ready()
   - Changed hover to use global_position instead of position for proper coordinate space
   - Cards now lift upward 20px with scale 1.12 on hover, return smoothly on exit

3. Completely redesigned stats layout in Card.gd and Card.tscn:
   - Removed all stat labels (AtkLabel, DefLabel, CostLabel, StatsRow, RarityBar) from inside CardFront
   - Created new StatsFloating Control node positioned below the card
   - Stats now render as floating text BELOW the card, eliminating overlap issues
   - Cost badge positioned at top-right corner overlapping card edge
   - ATK and DEF labels side-by-side below card
   - Rarity bar below ATK/DEF
   - Added proper deferred sizing to avoid anchor conflicts

4. Fixed CostLabel vanishing issue:
   - Added `if not is_inside_tree(): return` guard at top of _update_visuals()

5. Resolved anchor conflicts:
   - For filling parent elements: used anchor_preset = PRESET_FULL_RECT
   - For fixed size elements: set all anchors to 0, used offset_right/offset_bottom for size
   - Used set_deferred() for size properties to avoid immediate anchor conflicts

6. Verified no "DEK 0" labels exist through project-wide search

**Results:**
- No missing node errors in log
- P2 cards (top) do not react to mouse at all
- P1 cards (bottom) lift upward 20px on hover with scale 1.12, return smoothly on exit
- Stats render visibly BELOW each card as floating text, never overlapping
- Console prints "HOVER IN: [card name]" when hovering P1 cards
- All anchor warning eliminated through proper use of anchored/fixed size patterns and set_deferred()