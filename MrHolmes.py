
#!/usr/bin/python3

# ORIGINAL CREATOR: Luca Garofalo (Lucksi)
# AUTHOR: Luca Garofalo (Lucksi)
# Copyright (C) 2021-2023 Lucksi
# License: GNU General Public License v3.0

import os
import sys

# Всегда запускаем программу из корневой папки проекта.
PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))
os.chdir(PROJECT_DIR)

from Core.Support import Menu
from Core.Support import Font
from Core.Support import Language

filename = Language.Translation.Get_Language()


class Main:

    @staticmethod
    def Controll_Display():
        interface_file = os.path.join("Display", "Display.txt")

        if not os.path.isfile(interface_file):
            print(
                Font.Color.YELLOW
                + "[!] Display configuration not found. Using Desktop mode."
            )
            return "Desktop"

        with open(interface_file, "r", encoding="utf-8") as file:
            conf = file.read().strip()

        if conf not in ("Desktop", "Mobile"):
            print(
                Font.Color.RED
                + "[!] Invalid display configuration: "
                + conf
            )
            sys.exit(1)

        return conf

    @staticmethod
    def Menu(mode):
        Menu.Main.main(mode)


if __name__ == "__main__":
    mode = Main.Controll_Display()

    try:
        Main.Menu(mode)

    except KeyboardInterrupt:
        print(
            Font.Color.RED
            + "\n\n[!]"
            + Font.Color.WHITE
            + Language.Translation.Translate_Language(
                filename, "Default", "KeyC", "None"
            )
        )
        sys.exit(0)

    except ModuleNotFoundError as error:
        print(
            Font.Color.RED
            + "\n\n[!]"
            + Font.Color.WHITE
            + Language.Translation.Translate_Language(
                filename, "Default", "Internal", "None"
            ).format(str(error))
        )
        sys.exit(1)
