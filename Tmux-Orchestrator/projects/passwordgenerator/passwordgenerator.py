# Save the code to a file
import os
file_path = "projects/PasswordGenerator/password_generator.py"
os.makedirs(os.path.dirname(file_path), exist_ok=True)
with open(file_path, "w") as f:
    f.write("""import argparse
import secrets
import string

def generate_password(length=16, include_digits=True, include_special=True, include_uppercase=True, include_lowercase=True):
    \"\"\"Generates a random password based on specified criteria.\"\"\"

    characters = ""
    if include_digits:
        characters += string.digits
    if include_special:
        characters += string.punctuation
    if include_uppercase:
        characters += string.ascii_uppercase
    if include_lowercase:
        characters += string.ascii_lowercase

    if not characters:
        raise ValueError("At least one character set must be selected.")

    password = ''.join(secrets.choice(characters) for _ in range(length))
    return password


def main():
    \"\"\"Parses command-line arguments and generates passwords.\"\"\"

    parser = argparse.ArgumentParser(description="Generate strong passwords.")
    parser.add_argument("-l", "--length", type=int, default=16, help="Length of the password (default: 16)")
    parser.add_argument("-n", "--num", type=int, default=1, help="Number of passwords to generate (default: 1)")
    parser.add_argument("--no-digits", action="store_false", dest="include_digits", help="Exclude digits")
    parser.add_argument("--no-special", action="store_false", dest="include_special", help="Exclude special characters")
    parser.add_argument("--no-uppercase", action="store_false", dest="include_uppercase", help="Exclude uppercase letters")
    parser.add_argument("--no-lowercase", action="store_false", dest="include_lowercase", help="Exclude lowercase letters")
    parser.add_argument("-o", "--output", type=str, help="Output file to save passwords")

    args = parser.parse_args()

    try:
        passwords = [generate_password(args.length, args.include_digits, args.include_special, args.include_uppercase, not args.no_lowercase) for _ in range(args.num)]

        if args.output:
            try:
                with open(args.output, "w") as f:
                    for password in passwords:
                        f.write(password + "\\n")
                print(f"Passwords saved to {args.output}")
            except Exception as e:
                print(f"Error writing to file: {e}")
        else:
            for password in passwords:
                print(password)

    except ValueError as e:
        print(f"Error: {e}")


if __name__ == "__main__":
    main()""")
print(f"Code saved to {file_path}")