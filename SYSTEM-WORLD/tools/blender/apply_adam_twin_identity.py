"""Deprecated compatibility guard.

Adam is intentionally clean-shaven. This legacy entry point must never add
beard or moustache geometry. The visual-review workflow no longer invokes it.
"""
import sys

def main():
    print("ADAM_CLEAN_SHAVEN: no beard or moustache will be generated")
    # Fail loudly if an old workflow still tries to use this deprecated step.
    raise SystemExit("Deprecated facial-hair generation disabled: Adam must remain clean-shaven.")

if __name__ == "__main__":
    main()
