import argparse
import secrets
import string

def generate_password(length, include_digits, include_symbols, exclude_chars):
    """Generates a random password based on specified criteria."""

    characters = string.ascii_letters
    if include_digits:
        characters += string.digits
    if include_symbols:
        characters += string.punctuation

    if exclude_chars:
        characters = ''.join(c for c in characters if c not in exclude_chars)

    if not characters:
        return "Error: No characters available to generate password."

    password = ''.join(secrets.choice(characters) for _ in range(length))
    return password

def main():
    """Main function to parse arguments and generate password."""
    parser = argparse.ArgumentParser(description="Generate a strong password.")
    parser.add_argument("-l", "--length", type=int, default=16,
                        help="Length of the password (default: 16)")
    parser.add_argument("-d", "--include-digits", action="store_true",
                        help="Include digits in the password")
    parser.add_argument("-s", "--include-symbols", action="store_true",
                        help="Include symbols in the password")
    parser.add_argument("-e", "--exclude-chars", type=str, default="",
                        help="Exclude specific characters from the password")
    parser.add_argument("-f", "--file", type=str,
                        help="Save the password to a file")

    args = parser.parse_args()

    password = generate_password(args.length, args.include_digits, args.include_symbols, args.exclude_chars)

    if "Error" in password:
        print(password)
        return
    
    print(f"Generated Password: {password}")

    if args.file:
        try:
            with open(args.file, "w") as f:
                f.write(password + "\n")
            print(f"Password saved to {args.file}")
        except Exception as e:
            print(f"Error saving to file: {e}")

if __name__ == "__main__":
    main()