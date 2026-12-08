# Secure update policy.
# Automatic replacement is intentionally disabled: upstream releases are not
# verified with a trusted signing key in this project version.
from Core.Support import Font, Language

filename = Language.Translation.Get_Language()

class Downloader:
    @staticmethod
    def Check_Creds():
        print(Font.Color.YELLOW + "\n[!] Automatic updates are disabled for security.")
        print("The upstream repository does not provide a signing key configured here.")
        print("Review changes manually, verify the release/commit signature, then update.")
        input("Press Enter to continue...")

    @staticmethod
    def Update():
        raise RuntimeError(
            "Automatic update refused: no trusted upstream signing key is configured. "
            "Use a manually reviewed, signature-verified release."
        )
