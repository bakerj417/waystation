"""Classifies an NPC's FactionTemplate row (wago FactionTemplate: FactionGroup, FriendGroup, EnemyGroup).

Group mask bits (cmangos mangos-classic FactionGroupMask): 1 player, 2 Alliance, 4 Horde, 8 monster.
"""
GROUP_PLAYER = 1
GROUP_ALLIANCE = 2
GROUP_HORDE = 4


def faction_of_template(template: list[int] | None) -> str:
    """Returns "A", "H", "N" (friendly or neutral to both) or "X" (hostile to all players)."""
    if template is None:
        return "N"
    _, _, enemy = template
    if enemy & GROUP_PLAYER:
        return "X"
    hostile_to_alliance = bool(enemy & GROUP_ALLIANCE)
    hostile_to_horde = bool(enemy & GROUP_HORDE)
    if hostile_to_alliance and hostile_to_horde:
        return "X"
    if hostile_to_horde:
        return "A"
    if hostile_to_alliance:
        return "H"
    return "N"
