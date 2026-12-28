local ui = require("openmw.ui")
local commonData = require("scripts.advanced_world_map.common")

local this = {}

this.mapMarkerTexture = ui.texture{ path = commonData.mapMarkerPath }
this.mapMarker45Texture = ui.texture{ path = commonData.mapMarkerForExPath }

this.iconPaths = {
    [commonData.doorTypeId.dwemer] = commonData.doorIconsDir.."dwemer.png",
    [commonData.doorTypeId.daedra] = commonData.doorIconsDir.."daedric.png",
    [commonData.doorTypeId.cave] = commonData.doorIconsDir.."cave.png",
    [commonData.doorTypeId.vault] = commonData.doorIconsDir.."vault.png",
    [commonData.doorTypeId.velothi] = commonData.doorIconsDir.."velothi.png",
    [commonData.doorTypeId.tomb] = commonData.doorIconsDir.."tomb.png",
    [commonData.doorTypeId.ashlander] = commonData.doorIconsDir.."ashlander.png",
    [commonData.doorTypeId.ship] = commonData.doorIconsDir.."ship.png",
    [commonData.doorTypeId.fort] = commonData.doorIconsDir.."fort.png",
    [commonData.doorTypeId.mine] = commonData.doorIconsDir.."mine.png",
    [commonData.doorTypeId.pub] = commonData.doorIconsDir.."pub.png",
    [commonData.doorTypeId.shop] = commonData.doorIconsDir.."shop.png",
    [commonData.doorTypeId.alchemyShop] = commonData.doorIconsDir.."alchemy.png",
    [commonData.doorTypeId.ingredientShop] = commonData.doorIconsDir.."alchemy.png",
    [commonData.doorTypeId.mageShop] = commonData.doorIconsDir.."mage.png",
    [commonData.doorTypeId.lockpickShop] = commonData.doorIconsDir.."lockpick.png",
    [commonData.doorTypeId.bookShop] = commonData.doorIconsDir.."book.png",
    [commonData.doorTypeId.repairShop] = commonData.doorIconsDir.."smith.png",
    [commonData.doorTypeId.trainerShop] = commonData.doorIconsDir.."trainer.png",
    [commonData.doorTypeId.armorShop] = commonData.doorIconsDir.."armor.png",
    [commonData.doorTypeId.weaponShop] = commonData.doorIconsDir.."weapon.png",
    [commonData.doorTypeId.clothingShop] = commonData.doorIconsDir.."clothing.png",

    [commonData.doorTypeId.telvanniHouse] = commonData.doorIconsDir.."telvanni.png",
    [commonData.doorTypeId.redoranHouse] = commonData.doorIconsDir.."redoran.png",
    [commonData.doorTypeId.indorilHouse] = commonData.doorIconsDir.."indoril.png",
    [commonData.doorTypeId.dresHouse] = commonData.doorIconsDir.."dres.png",
    [commonData.doorTypeId.hlaaluHouse] = commonData.doorIconsDir.."hlaalu.png",
    [commonData.doorTypeId.dagothHouse] = commonData.doorIconsDir.."dagoth.png",
    [commonData.doorTypeId.faction] = commonData.doorIconsDir.."faction.png",

    [commonData.doorTypeId.regularDoor] = commonData.doorIconsDir.."door.png",
    [commonData.doorTypeId.exitDoor] = commonData.doorIconsDir.."exit.png",
}

this.detailedDoorTexture = ui.texture{ path = commonData.doorIconsDir.."door.png" }
this.detailedExitTexture = ui.texture{ path = commonData.doorIconsDir.."exit.png" }

this.detailedDoorTextures = {
    [commonData.doorTypeId.dwemer] = ui.texture{ path = commonData.doorIconsDir.."dwemer.png" },
    [commonData.doorTypeId.daedra] = ui.texture{ path = commonData.doorIconsDir.."daedric.png" },
    [commonData.doorTypeId.cave] = ui.texture{ path = commonData.doorIconsDir.."cave.png" },
    [commonData.doorTypeId.vault] = ui.texture{ path = commonData.doorIconsDir.."vault.png" },
    [commonData.doorTypeId.velothi] = ui.texture{ path = commonData.doorIconsDir.."velothi.png" },
    [commonData.doorTypeId.tomb] = ui.texture{ path = commonData.doorIconsDir.."tomb.png" },
    [commonData.doorTypeId.ashlander] = ui.texture{ path = commonData.doorIconsDir.."ashlander.png" },
    [commonData.doorTypeId.ship] = ui.texture{ path = commonData.doorIconsDir.."ship.png" },
    [commonData.doorTypeId.fort] = ui.texture{ path = commonData.doorIconsDir.."fort.png" },
    [commonData.doorTypeId.mine] = ui.texture{ path = commonData.doorIconsDir.."mine.png" },
    [commonData.doorTypeId.pub] = ui.texture{ path = commonData.doorIconsDir.."pub.png" },
    [commonData.doorTypeId.shop] = ui.texture{ path = commonData.doorIconsDir.."shop.png" },
    [commonData.doorTypeId.alchemyShop] = ui.texture{ path = commonData.doorIconsDir.."alchemy.png" },
    [commonData.doorTypeId.ingredientShop] = ui.texture{ path = commonData.doorIconsDir.."alchemy.png" },
    [commonData.doorTypeId.mageShop] = ui.texture{ path = commonData.doorIconsDir.."mage.png" },
    [commonData.doorTypeId.lockpickShop] = ui.texture{ path = commonData.doorIconsDir.."lockpick.png" },
    [commonData.doorTypeId.bookShop] = ui.texture{ path = commonData.doorIconsDir.."book.png" },
    [commonData.doorTypeId.repairShop] = ui.texture{ path = commonData.doorIconsDir.."smith.png" },
    [commonData.doorTypeId.trainerShop] = ui.texture{ path = commonData.doorIconsDir.."trainer.png" },
    [commonData.doorTypeId.armorShop] = ui.texture{ path = commonData.doorIconsDir.."armor.png" },
    [commonData.doorTypeId.weaponShop] = ui.texture{ path = commonData.doorIconsDir.."weapon.png" },
    [commonData.doorTypeId.clothingShop] = ui.texture{ path = commonData.doorIconsDir.."clothing.png" },

    [commonData.doorTypeId.telvanniHouse] = ui.texture{ path = commonData.doorIconsDir.."telvanni.png" },
    [commonData.doorTypeId.redoranHouse] = ui.texture{ path = commonData.doorIconsDir.."redoran.png" },
    [commonData.doorTypeId.indorilHouse] = ui.texture{ path = commonData.doorIconsDir.."indoril.png" },
    [commonData.doorTypeId.dresHouse] = ui.texture{ path = commonData.doorIconsDir.."dres.png" },
    [commonData.doorTypeId.hlaaluHouse] = ui.texture{ path = commonData.doorIconsDir.."hlaalu.png" },
    [commonData.doorTypeId.dagothHouse] = ui.texture{ path = commonData.doorIconsDir.."dagoth.png" },
    [commonData.doorTypeId.faction] = ui.texture{ path = commonData.doorIconsDir.."faction.png" },

    [commonData.doorTypeId.regularDoor] = this.detailedDoorTexture,
    [commonData.doorTypeId.exitDoor] = this.detailedExitTexture,
}


return this