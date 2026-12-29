extends NPC

func _ready():
    super()
    tree_index = 0

func switch_dialogue():
    match tree_index:
        0:
            tree_index += 1
            print("Switched Test NPC's tree index to '1'")
        1:
            tree_index -= 1
            print("Switched Test NPC's tree index to '0'")
        _:
            tree_index = 0
            print("Set Test NPC's tree index to '0'")
