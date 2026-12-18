import gspread
from google.oauth2.service_account import Credentials

SERVICE_ACCOUNT_FILE = "google_service_account.json"

SCOPES = [
    "https://www.googleapis.com/auth/spreadsheets",
    "https://www.googleapis.com/auth/drive.readonly"
]

credentials = Credentials.from_service_account_file(
    SERVICE_ACCOUNT_FILE,
    scopes=SCOPES
)

client = gspread.authorize(credentials)

spreadsheet = client.open("courier_shifts_incentives")
worksheet = spreadsheet.sheet1

print("Spreadsheet opened successfully")

rows = worksheet.get_all_values()

print(f"Rows retrieved: {len(rows)}")
print(rows[:5])
