# Import Wizard — Admin guide

**For:** Caboodle platform admins · **Where:** caboodle.admin → *Data* → **Import Wizard** · **Updated:** 2026-11-25 (after P15)

The Import Wizard takes a messy CSV or Excel file and imports it into Caboodle through a **recipe**. The recipe says where the table is and how each import field is made from the file. Claude suggests the recipe and you check it. Nothing is imported until you've seen the preview and pressed **Import**.

It imports **Contacts**, **Simple promotions**, **Retailers**, **Distributors**, **Regions**, **Categories**, **Banners**, **Delivery methods**, **Distributor DCs**, **Retailer regions**, **Banner SKUs**, **Price lists** and **Product specs**.

---

## Switching it on

*Import Wizard → Usage & settings → Settings*

- **Import wizard:** on or off for everyone. Off stops every import, including those already in progress, until it's back on.
- **Each import** can be switched on or off. All start off.
- **Claude:** AI suggestions. Off means the wizard matches columns by name only.
- **Messy files:** lets Claude read the whole sheet of a file that isn't a clean table (it costs more).
- **Monthly budget** and **Warn at:** emails go to Ask Caboodle's alert list when this month's AI spend passes each percentage. At 100 % the AI stops until next month (UTC) and the wizard matches by name.

Save asks first when it turns the wizard or an import off.

## One import

1. **Upload:** *Import Wizard → Upload*, pick the import, and drop the file (CSV, XLSX, XLS or XLSB, up to 50 MB).
2. **Read:** the wizard finds the table. If a saved recipe fits the file's layout, it's used and you may land straight on the Preview.
3. **Recipe:** check it line by line.
   - **The table line:** the sheet, the header row and where the rows end. The eye shows the sheet; the pencil changes it. When a row holds several people (a main contact and a team, one per line), a "2 groups · one per line" chip says so; when it holds a price per column (one per distributor), "Columns to rows".
   - **One line per field:** where the value comes from and its steps (trim, lower-case, phone cleanup…). A red dot marks a required field.
   - **Same for the whole file:** use this for a value the file doesn't hold, such as the brand for Contacts (a brand picker), or a price list's distributor and a product's category (picked from the brand's own).
   - **Ask Claude again:** with a note saying what's wrong, up to 2 times per import.
   - **The JSON view** shows the whole recipe and edits what the guided view can't (combined columns, groups).
4. **Preview:** counts (rows read, to import, skipped, rejected, warnings), the problems, and the records themselves. Every rejected row says why. **More than 10 % of rows rejected blocks the import**: fix the recipe or the file first.
5. **Import:** the result shows what was sent, imported and refused, with the error file to download.

**Simple promotions** add a step before the import:

- **Questions:** account names, brands or promotion names the wizard couldn't match. Answer each one, or leave it out.
- **Deals:** deals the wizard couldn't read are *held*. Type their values, leave them out, or **Ask Claude** for suggestions. Every suggestion has to be accepted by you before it's used.
- **Save N promotions** saves them in the background.

**Names to match.** A value that must name a record in Caboodle (a contact's brand, a banner's retailer, a price's distributor, a product's category) is matched as the importer matches it. One the wizard can't match is listed in the recipe's **Names** card, with suggestions: pick the record, find it in Caboodle's list, or leave those rows out. The answer is kept in the recipe. On the Preview, rows whose names don't match are rejected, and **Match them** goes back to the card.

**The master-data lists** (Retailers, Distributors, Regions, Categories, Banners, Delivery methods, Distributor DCs, Retailer regions, Banner SKUs, Price lists, Product specs) are matched to what Caboodle already has (a category within its brand). A line under the Preview's counts, **In Caboodle**, says how many are new, how many change, and how many stay as they are:

- **New names are added.** Retailers, distributors and regions are shared lists every brand sees, so check new names under *To check*. A name that differs from one Caboodle has only in case, spaces or punctuation ("Kroger Co." next to "Kroger Co") is flagged: importing it adds a second one.
- **A name Caboodle has** gets the file's Image URL (a region's Address). Rows that would change nothing, or have no value in the file, are left out, so Caboodle keeps its own.
- **A name twice in the file** is left out when it brings nothing new; when its values differ, the last one wins.

**Price lists:**

- A product is found by name within the brand, or by its UPC. Its category is taken from the product. The distributor must be one linked to the brand.
- A list with a price column per distributor becomes a price per column ("Columns to rows"); each column's header is asked once in the Names card.
- A new price with a per-unit price and a valid-from date re-prices the product's promotions at that distributor from that date; the Preview says how many.

**Product specs:**

- A product is found by its UPC, leading zeros ignored, **across all brands**. A UPC that is another brand's product, or that two products share, is rejected: the importer would move or change the wrong product.
- For a product Caboodle has, a blank cell keeps Caboodle's value; the category, name and case pack are only needed for a new product.
- A new product gets an empty price at each of its brand's distributors and a Not Active SKU at every banner; the Preview says how many new products there are.

## Saved recipes

When an import went well, use **Save recipe** to save it for reuse, either new or as a new version of one you have. The next file with the same layout picks it up by itself. *Import Wizard → Saved recipes* lists them, with their versions; you can rename, archive or restore them.

## What Claude sees and costs

- **Clean files:** the table's headers and up to 20 sample rows. Haiku 5.5, well under a cent per file.
- **Messy files:** the sheet's first 200 and last 50 rows. Sonnet 5.5, about 3 cents per file.
- Cells under headers that look like passwords or credentials are blanked before anything is sent.
- **Usage & settings → Usage** shows the month's spend, calls and top spenders. **Imports** shows each import's history and its AI calls.

## When it says no

| Message | What to do |
|---|---|
| The import wizard is turned off. | Settings: switch it on |
| Imports of *X* aren't switched on in the import wizard. | Settings: switch on that import |
| You don't have permission to import *X*. | The import needs that import's own permission |
| … isn't available in support access. | Leave support access; the wizard works only as yourself |
| This month's AI budget for the import wizard is used up. | Raise the budget in Settings, or carry on without AI |
| *N* of *M* rows were rejected, more than the 10 % allowed. | Fix the recipe or the file. The reasons show on the Preview once fewer rows are rejected (showing them here is L35) |
| UPC '…' is *Brand*'s product '…' in Caboodle | Another brand owns that UPC: fix the file, or the product in Caboodle |
| More than one product in Caboodle has the UPC '…' | Fix the duplicate products in Caboodle first |
| Category Name is required for a new product. | Map a category column, or pick the category for the whole file |
| The stacked cells in *Team* don't line up … | That row holds a different number of lines per column; fix it in the file |

## Housekeeping

- An import with no activity for **14 days** expires, and its files are removed.
- Error files are kept for **7 days**.
- An import's history stays visible to admins under **Usage & settings → Imports**.
