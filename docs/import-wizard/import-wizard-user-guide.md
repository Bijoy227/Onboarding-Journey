# Import Wizard — User guide

**For:** platform admins, brokerages and brand users · **Updated:** 2026-12-01 (after P18)

The Import Wizard takes a CSV or Excel file in whatever layout it comes in and imports it into Caboodle through a **recipe**. The recipe says where the table is in the file and how each field is made from its columns. Claude writes the first recipe and you check it. **Nothing is imported until you've seen the preview and pressed Import.**

| Who | Where | What they can import |
|---|---|---|
| **Platform admin** | caboodle.admin → *Data Mapping* → **Import Wizard** | Master data for every brand: Contacts, Simple promotions, Retailers, Distributors, Regions, Categories, Banners, Delivery methods, Distributor DCs, Retailer regions, Banner SKUs, Price lists, Product specs |
| **Brand user** (the brand's own account) | caboodle.web → the brand's pages → the **Import Wizard** icon in the header (after Files) | The brand's own data: Categories, Product specs, Price lists, Monthly report actuals, SPINS item ranking, SPINS stores insight, Category reviews, Simple promotions |
| **Brokerage, working in a brand** | caboodle.web → pick the brand → the **Import Wizard** icon | The same imports as the brand, for that brand |
| **Brokerage, on its own pages** (no brand picked) | caboodle.web → the **Import Wizard** icon | The brokerage's own Category reviews, and Distributor APL for its brands |

KeHE, UNFI and Distributor sales keep their own uploads. Promo rules stay closed to brands for now.

---

## 1. Platform admin: switching it on

*caboodle.admin → Import Wizard → Usage & settings → **Settings***

**The wizard**
- **Import wizard:** on or off for everyone. Off stops every import, including those in progress.
- **Each import:** switched on one by one. All start off.

**Claude**
- **Claude:** Claude writes each import's first recipe and suggests values for held deals. Off means columns are matched by name only.
- **Messy files:** Claude also finds the table in a messy file (titles, merged headers, totals, several tables). This is slower and costs more.
- **Monthly budget** and **Warn at:** emails go out as the month's AI spend passes each percentage. At 100% Claude stops until the next month and columns are matched by name.

**Brands** (who can import on a brand's pages)
- **Brands can import:** on lets a brand's own users, and brokerages working in that brand, use the wizard.
- **One switch per import:** opens that import to brands. An import marked *Brand pages only* is never in the admin's own list.

**Brokerages** (who can import on a brokerage's own pages)
- **Brokerages can import:** on lets people on a brokerage's own pages (no brand picked) use the wizard.
- **One switch per import:** opens Category reviews or Distributor APL to brokerages.

**Organizations' AI** (Claude for brands and brokerages)
- Claude works for a brand or a brokerage only when it has a row here. Click **+**, pick the organization, switch on **Claude on its brand pages**, and set **AI imports a day** (default 20).
- Without a row, that organization's users still import, but columns are matched by name.
- Platform admins only need the **Claude** switch above.

**The module** (who sees the menu item)
- *caboodle.admin → Platform → **Module Configuration***: assign the **Import Wizard** module to the brand (brand pages) or to the brokerage (its own pages), like any other module.
- A person also needs Import permission for what they import: a brand user needs it for Product specs to import product specs, and a brokerage needs it for Distributor APL on any of its brands.

**Checklist to open it to an organization:** wizard on → the import on → *Brands can import* or *Brokerages can import* on, with that import opened → the module assigned → (for AI) a row under *Organizations' AI*.

## 2. One import, step by step (everyone)

1. **Upload.** Use *Import Wizard → Upload*, pick the import and drop the file (CSV, XLSX, XLS or XLSB, up to 50 MB). On brand and brokerage pages you can also start from the page's own upload: under its upload dialog there's a line **"Use the Import Wizard"**.
2. **Read.** The wizard finds the table. If a saved recipe fits the file's layout, it's used, and you may land straight on the Preview.
3. **Recipe.** Check it line by line.
   - **Recipe by Claude** (on the right) says in a few lines what Claude did and what it left out. **Ask Claude again**, with a note, can be used up to 2 times per import.
   - **The table line:** the sheet, the header row and where the rows end. The eye shows the sheet; the pencil changes it.
   - **One line per field:** which column it comes from, plus steps such as trim or phone cleanup. A red dot marks a required field.
   - **Same for the whole file:** use this for a value the file doesn't hold, such as one distributor for a whole price list.
   - **Names:** values that must match a record in Caboodle (a retailer, a category, a product) but don't are listed with suggestions. Pick the record or leave those rows out. The answer is kept in the recipe.
4. **Preview.** Shows the counts (rows read, to import, skipped, rejected, warnings), every problem with its reason, and the records themselves.
   - **In Caboodle** says how many records are new and how many change.
   - More than 10% of rows rejected blocks the import: fix the recipe or the file first.
5. **Import.** The result shows what was imported and what was refused, with an error file to download.

**Simple promotions** use the Simple Entries page's own columns: Retailer, Banner, Category, Product Name, UPC, EDLP Y/N, EDLP Event Name, Everyday Allowance, Event Name, Start Date, End Date, OI%, MCB %, Scan $, TPR $, Ad/TPR Fees $ and Comments, with the **Promotion Title** and **Plan year** given once. What a file says in its own way (a deal written as text, a status, a month header, notes) is listed under **Read from the file**, each line saying which fields it fills. The file can hold one sheet per product or per month (each sheet's name or a title cell can fill a field), or products or months as blocks of columns side by side. Distributor deals aren't imported: Simple Entries holds retailer deals. A file with no status column is imported as the page's rows are.

**How the wizard reads your file** (in the Recipe step, closed until you open it) says which sheets are read and which are left out and why, where the table is, what one record is, and how each field is filled. When the AI wasn't sure about something, it is listed there to check.

Promotions add a step before the import. Answer the retailer, product, brand or promotion names the wizard couldn't match. Fill in the deals it couldn't read, or **Ask Claude** for suggestions; each suggestion has to be accepted by you. Then **Save N promotions**.

**Saved recipes.** When an import went well, use **Save recipe**. The next file with the same layout picks it up by itself, with no Claude call. *Import Wizard → Saved recipes* lists them, with versions, rename and archive.

**Cancel import** (top right) drops an import at any step before Import. Nothing is written.

## 3. Brand users

- Find it with the **Import Wizard** icon in the header (after Files), or through "Use the Import Wizard" under these uploads:
  - Product Specs → Categories, Products and Pricing (*Add → Upload*)
  - Monthly report → Import
  - SPINS item ranking and SPINS stores insight → Upload
  - Category review → Import
  - Simple Entries
- The list shows **Mine** (your imports) or **Everyone** (all of the brand's imports).
- Each import is matched within the brand: its own categories, products, distributors and retailers.

## 4. Brokerages

**In a brand** (pick the brand first): everything in section 3 applies, for that brand.

**On the brokerage's own pages** (no brand picked):
- Find it with the **Import Wizard** icon in the header (after Files), or through "Use the Import Wizard" under:
  - **Distributor APL → Upload:** one file for all of the brokerage's brands.
    - The warehouse is matched by its name.
    - The product is matched by its UPC (leading zeros and dashes dropped), among the brands the person may import APL for.
    - The preview shows which lines are new and which change (item code, case cost, unit cost).
  - **Category Review → Actions → Upload Category Review:** the brokerage's own category reviews.
- These imports belong to the brokerage. They don't show in any brand's list.

## 5. What Claude sees and costs

- **Clean files:** the headers and up to 20 sample rows go to Haiku. That's about $0.001 per file.
- **Messy files:** the sheet's first 200 and last 50 rows go to Sonnet. That's about 3 cents per file.
- **Not sent:** cells under headers that look like passwords or credentials are blanked first.
- **A saved recipe that fits** uses no Claude at all.
- *Usage & settings → **Usage*** shows the month's spend, calls and top spenders. **Imports** shows each import, who it was for (platform, brokerage or brand), and its AI calls.

## 6. When it says no

| Message | What to do |
|---|---|
| The import wizard is turned off. | Admin: Settings → switch it on |
| Imports of *X* aren't switched on … | Admin: switch on that import (and open it to brands or brokerages) |
| You don't have permission to import *X*. | The person needs Import on that import's own module |
| No menu item / no "Use the Import Wizard" line | The Import Wizard module isn't assigned to the organization, or the import isn't opened to it |
| Columns matched by name (no "Recipe by Claude") | Claude is off, the organization has no AI row, its imports for the day are used, or the budget is used |
| This month's AI budget … is used up. | Admin: raise the budget, or carry on without AI |
| *N* of *M* rows were rejected, more than the 10% allowed. | Fix the recipe or the file |

## 7. Housekeeping

- An import with no activity for **14 days** expires and its files are removed.
- Error files are kept for **7 days**.
- Admins see every import's history under *Usage & settings → Imports*.
