Fixed Card Node Access Issues by replacing %NodeName accessors with explicit $ paths in Card.gd

**Why:** The original code used "%NodeName" syntax for accessing nodes which relies on unique names being set in the scene. This was causing "Node not found" errors for %AtkLabel, %DefLabel, %CostBadge, %RarityBar, %StatsRow, and %CostLabel during instantiation.

**How to apply:** 
1. In Card.gd, replaced all @onready var declarations using % syntax with explicit $ paths:
   - %CardBack → $CardBack
   - %CardFront → $CardFront
   - %ArtworkRect → $CardFront/ArtworkRect
   - %NameLabel → $CardFront/NameLabel
   - %CostLabel → $CardFront/CostBadge/CostLabel
   - %AtkLabel → $CardFront/StatsRow/AtkLabel
   - %DefLabel → $CardFront/StatsRow/DefLabel
   - %GlareLayer → $GlareLayer
   - %RarityBar → $CardFront/RarityBar
   - %CostBadge → $CardFront/CostBadge
   - %StatsRow → $CardFront/StatsRow

2. Removed unique_name_in_owner = true from nodes that were being accessed via % syntax since we're now using explicit paths

This ensures reliable node access regardless of unique name settings in the scene.