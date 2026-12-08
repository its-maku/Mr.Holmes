# Local-only GUI server. The PHP development server must never be exposed to a LAN/Internet.
import os
import subprocess
from time import sleep
from configparser import ConfigParser
from Core.Support import Font, Language

class Controller:
    @staticmethod
    def Gui():
        filename = Language.Translation.Get_Language()
        print(Font.Color.BLUE + "\n[I]" + Font.Color.WHITE +
              Language.Translation.Translate_Language(filename, "Database", "Active", "None"))
        process = None
        try:
            process = subprocess.Popen(
                ["php", "-S", "127.0.0.1:5001", "-t", "GUI"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                shell=False
            )
            sleep(2)
            if process.poll() is not None:
                raise RuntimeError("PHP server failed to start; check that PHP is installed and port 5001 is free.")
            print(Font.Color.BLUE + "\n[I]" + Font.Color.WHITE +
                  Language.Translation.Translate_Language(filename, "Database", "Link", "None") +
                  "http://127.0.0.1:5001")
            input(Font.Color.WHITE + Language.Translation.Translate_Language(
                filename, "Database", "Quit", "None"))
        except FileNotFoundError:
            print(Font.Color.RED + "\n[!] PHP executable was not found.")
            input()
        except Exception as exc:
            print(Font.Color.RED + "\n[!] " + str(exc))
            input()
        finally:
            if process is not None and process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
            for token in ("GUI/Session/Token.txt", "GUI/Graphs/Temp.txt", "GUI/Graphs/TempEncode.txt"):
                try:
                    if os.path.isfile(token):
                        os.remove(token)
                except OSError:
                    pass
