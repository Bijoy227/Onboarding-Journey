# Caboodle guide — batch 1 of 3, for review

Draft of 30 November 2026, for review with Constance. Generated from the guide file in the code, so what you approve is exactly what Ask Caboodle reads.

Ask Caboodle answers questions about how Caboodle works (what a term means, how things connect, the rules the app follows) only from these entries. We wrote each one from Caboodle's code, not from memory. Until you approve an entry, only Caboodle's own team sees answers that use it, marked "not yet reviewed".

What we ask of you: for each entry, mark Keep, Change or Drop; write any correction in your own words; and note how your clients say it (the words they use), so Ask Caboodle understands them. The entries give no steps in the app (where to click): those come after the new screens.

This batch: Your organization and access, Retailers, banners, stores and distributors, Products, prices and authorizations (27 entries).

## Questions to settle first

The code doesn't settle these; your answers decide the wording.

- **24. Authorization:** The app doesn't define what each status means. What do Pending, Commit and Approved mean for your clients, which comes first, and which statuses count as "authorized"?
- **26. Distributor APL:** The BA's documents also read APL as "Authorized Price List", and their memo says the Retail APL and Distributor APL names are awaiting a ruling. Which names do your clients use?

## Your organization and access

### 1. Organization

For: everyone. Also called: company, organization type.

**What it means.** An organization is a company that uses Caboodle: either a brand or a brokerage. People use Caboodle as members of an organization, and what they see depends on the organization's modules and their own access.

**Rules**

- Every organization is either a brand or a brokerage; there are no other types.
- A new organization starts with no modules switched on; Caboodle's platform admins switch them on.
- A person can belong to several organizations and works in one at a time.
- When Caboodle suspends an organization, its members lose access to it, and a suspended brand also disappears for the brokerages connected to it.
- While an organization is suspended nobody can join it, nobody can open it in the app, not even Caboodle's team, and its members, invitations, join requests, email domains, roles and brand access can't be changed until Caboodle restores it. Caboodle's platform admins can still look at its members, invitations, join requests and domains.

**Example.** An ice cream brand is one organization; the brokerage that represents it at retailers is another.

**Related:** 2. Brand, 3. Brokerage, 5. Members and roles, 8. Module, 4. Brand connection

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 2. Brand

For: everyone. Also called: brand organization, cpg brand, manufacturer.

**What it means.** A brand is a company that makes products and sells them through distributors to retailers. In Caboodle a brand is an organization, and its products, prices, promotions, sales data and contacts belong to it.

**Rules**

- A brand's own records (products, prices, promotions, distributor sales, SPINS data, contacts) are seen only by the brand and the brokerages connected to it.
- A brand can be represented by several brokerages, each through its own connection.
- Retailers, banners, stores, regions and distributors are shared reference data that every brand uses.

**Example.** An ice cream brand keeps its products, list prices and promotions in Caboodle and sees what KeHE and UNFI shipped to stores.

**Related:** 1. Organization, 3. Brokerage, 4. Brand connection, 19. Product

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 3. Brokerage

For: everyone. Also called: broker, broker company, brokerage organization, food broker.

**What it means.** A brokerage is a company that represents brands at retailers. In Caboodle a brokerage is an organization: it works on the brands connected to it and keeps its own records about them, such as market overviews, category reviews and brand reports.

**Rules**

- A brokerage works on a brand only while a connection between the two is active.
- Records a brokerage writes about a brand, such as market overviews and brand reports, belong to that brokerage; another brokerage on the same brand never sees them.
- The brand sees the market overviews and brand reports about it, view only.
- A brokerage also has records of its own, apart from any brand: its list of category reviews and its files.

**Example.** A brokerage represents three brands; on each one it records market overviews that only it and that brand see.

**Related:** 4. Brand connection, 2. Brand, 51. Market overview, 50. Brand report, 48. Category review

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 4. Brand connection

For: everyone. Also called: connected brand, connected brokerage, brokerage connection, how brokerages work with brands.

**What it means.** A brand connection links a brand to a brokerage that represents it. While the connection is active, the brokerage's people can work on that brand in Caboodle.

**Rules**

- Only Caboodle's platform admins create, confirm, suspend or end a connection, and it is active as soon as it is created; neither the brand nor the brokerage requests or accepts it.
- A brand can have several brokerages; a brand and a brokerage have at most one open connection.
- On a connected brand, the brokerage gets every module the brand has switched on, plus its own brokerage modules. The brand doesn't choose which.
- Brokerage admins, and members whose role covers every connected brand, work on every connected brand; anyone else, such as a Broker, works only on the connected brands their admins give them.
- Some connections were carried over from Caboodle's earlier version because one of the brokerage's brokers worked on the brand there. Until a platform admin confirms one, only the people who already had the brand work on it: the brokerage's admins don't get it, and neither the brokerage nor the brand sees it among their connections.
- A suspended connection gives no access but keeps each person's brand access. An ended connection removes the brokerage people's access to that brand and can't be reopened: a new connection is needed.
- Brand members see the brand's brokerages and the brokerage people working on the brand, view only.

**Example.** Caboodle connects an ice cream brand to its brokerage; the brokerage admin then gives the brand to the broker who covers it.

**Related:** 2. Brand, 3. Brokerage, 7. Brand access, 8. Module, 9. Caboodle platform admin

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 5. Members and roles

For: everyone. Also called: member, members, role, roles, brand admin, brand member, brokerage admin, broker role, organization admin, permissions.

**What it means.** People use Caboodle as members of an organization. Each member has a role: it decides what they can manage in the organization and what they can do in its modules, and an admin can change a member's access on a single brand (brand access).

**Rules**

- A brand has two built-in roles, Organization Admin and Brand Member; a brokerage has Organization Admin and Broker. Nobody can change or delete a built-in role.
- Admins can manage everything in their organization: its details, members, invitations, join requests, email domains, roles, brand access and private files. Brand Members can see the organization, its members and its connections; Brokers can see the organization and its members.
- An organization's admins can make roles of their own, which belong to that organization only. A role has a name, an optional description, what it may manage (anything an admin can, except roles) and what it can do in modules: everything, or chosen actions on every module, with exceptions for single modules. A brokerage role sets this separately for the brokerage's own records and for connected brands, and says whether it covers every connected brand or only the brands given to each person. Admins can pick only modules switched on for their organization (in a brokerage, also its connected brands' modules).
- Caboodle's platform admin can also make a role for one chosen organization, or a role that every brand or every brokerage can use; only Caboodle changes those shared roles.
- A change to a role applies to everyone who holds it. A role can be deleted only while nobody uses it: no member, suspended or not, no pending invitation and no email domain that adds people with it.
- A member who can change roles assigns them, but only an Organization Admin, or Caboodle, can give the Organization Admin role. Nobody can change their own role, suspend or remove themselves, and an organization's own members can't take away its last active member who can change roles (Caboodle's team can).
- A suspended member keeps their place but has no access until reactivated; a removed member loses this organization only, not their account or their other organizations.
- A person whose Caboodle account is switched off has no access in any organization, even while their membership is active.

**Example.** In a brokerage, the Organization Admin invites a new Broker and gives them two of the brokerage's connected brands.

**Related:** 1. Organization, 6. Joining an organization, 7. Brand access, 8. Module, 9. Caboodle platform admin

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 6. Joining an organization

For: everyone. Also called: invitation, invite, access request, request to join, email domain, join, trusted domain, join without approval, decline invitation.

**What it means.** A person joins an organization by invitation, by asking to join and being approved, by joining directly from a trusted email domain, or by asking Caboodle for an organization of their own; Caboodle's platform admins can also add people.

**Rules**

- An invitation works for 7 days, and only for an account with the invited email address. Someone who already has a Caboodle account is asked to sign in rather than sign up; once signed in, anyone can find the pending invitations sent to their email and accept or decline each one. A declined invitation can't be accepted later, and nobody is emailed about it.
- Who may ask to join depends on the organization's joining rule: anyone, only people whose email domain is one of the organization's domains, or nobody (invitation only). Every active member who can approve requests gets an email about a new request, and approves or rejects it and picks the role. The person who asked gets an email with the decision; after a rejection they can ask again.
- Under the email-domain rule, invitations follow it too: an invitation can be sent, resent and accepted only for an email at one of the organization's domains.
- An email domain lets people with that domain find the organization. An admin can make a domain trusted, with a role chosen for it (never Organization Admin): a person with a confirmed email on that domain then joins directly with that role, without approval, unless the organization is invitation only, they have a pending invitation there (they accept it instead) or they were removed from it before (they ask instead). On other domains people ask to join. Each domain belongs to one organization, public email domains can't be added, and removing a domain never removes members.
- Anyone signed in can ask for a new brand or brokerage organization of their own, one request at a time; nothing is created until a Caboodle platform admin approves it. On approval the organization is created with the person as its admin, no modules switched on, and the joining rule the platform admin picks (invitation only unless they choose another); a rejection comes with a reason. Either way the person gets an email.
- A request takes the person's work email domain for the new organization (not a public email provider); the request is refused when another organization, or another waiting request, already holds that domain.
- A platform admin can add an existing account to a brand or brokerage directly, with no invitation email; the account must be active with its email confirmed. A brand's first member becomes its admin and later ones Brand Members unless the platform admin picks another role; a brokerage member's role is always chosen.

**Example.** A new team member gets an invitation, signs up with the invited email address within 7 days, and joins the brand.

**Related:** 5. Members and roles, 1. Organization

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 7. Brand access

For: everyone (mainly organization admins). Also called: full access, custom access, member access, follow the role, access override.

**What it means.** Brand access decides which brands a member can work on and what they can do on each: by default what their role gives, or what an admin sets for that member on that brand.

**Rules**

- On each brand a member's access follows their role (the default), or an admin sets it to full (every module the brand has switched on, with every action, whatever the role says) or custom (chosen modules with chosen actions: view, create, update, delete, import, export).
- In a brand, every member gets the brand when they join, following their role.
- In a brokerage, admins work on every connected brand, and so does anyone whose role covers every connected brand; others, such as Brokers, work only on the connected brands given to them. A brokerage member's access to the brokerage's own records, apart from any brand, follows their role in the same way unless an admin changes it.
- When a brokerage role stops covering every connected brand, the people holding it keep the brands they had, now given to them one by one. When an admin changes a member's role, they can also put all that member's brands back to following the new role.
- Admin roles can't be limited.
- A brand reached through a connection carried over from Caboodle's earlier version, and not yet confirmed, stays with the people who had it there: the brokerage's admins don't see it in anyone's brands and can't give it, and changing a person's brands leaves it in place. Once a platform admin confirms the connection, it works like any other.
- A brand a member has no access to is invisible to them, and its records answer as not found.

**Example.** A Broker given one brand with view-only access to approved promotions can open its promotions but not change them.

**Related:** 5. Members and roles, 4. Brand connection, 8. Module

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 8. Module

For: everyone. Also called: modules, feature, module settings, settings, switched on.

**What it means.** A module is one part of Caboodle, such as products and pricing, approved promotions, the distributor sales report or Ask Caboodle. An organization has only the modules Caboodle's platform admins switch on for it.

**Rules**

- Brands and brokerages have separate lists of modules; a brokerage on a connected brand also uses the brand's switched-on modules.
- Some modules need others: a module can't be switched on while one it depends on is off (market overview needs products, regions, retailers and distributors); switching on approved promotions also switches on the sandbox; and a module can't be switched off while a switched-on module depends on it.
- What a person may do in a module is one or more actions: view, create, update, delete, import and export. Their role decides which, and an admin can change it for one brand (brand access); a module the organization hasn't switched on gives nothing, whatever the role says.
- Module settings are limits per organization, such as how many versions a sandbox promotion may have, the largest data upload or the daily Ask Caboodle questions. Only Caboodle's platform admins change them. Every member can see the settings of the modules they can use, for their own organization or a connected brand they work on, with how much of a countable limit is used and how much is left; the limit on promotions per person isn't shown there, though it still applies.

**Example.** A brand without the SPINS module doesn't see SPINS reports or upload SPINS files.

**Related:** 1. Organization, 7. Brand access, 5. Members and roles, 9. Caboodle platform admin

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 9. Caboodle platform admin

For: everyone. Also called: platform admin, caboodle admin, support access, caboodle support, caboodle team, platform staff, caboodle staff.

**What it means.** Caboodle's platform admins are Caboodle's own team: the platform admin and the Caboodle staff given admin rights. They set up organizations and connections, switch modules on, set module settings and keep the shared reference data, and they can open any active organization to help.

**Rules**

- Only platform admins create, suspend or restore organizations and approve or reject requests for new ones; create, confirm, suspend or end brand connections; switch modules on or off; and change module settings.
- Only the platform admin, not staff, makes roles that every brand or every brokerage can use, or a role for one chosen organization; organizations make their own roles too.
- Only platform admins manage the shared retailers, banners, stores, regions, distributors and distribution centers, and the pipeline that loads distributor files.
- Caboodle staff (Platform Staff) each have a staff role and, if needed, extra admin rights of their own; they do only the platform work those rights cover. A change to their rights applies from their next action.
- New staff are invited by email, with a staff role or chosen admin rights, by the platform admin or staff allowed to manage staff. The invitation works for 7 days; the person registers from its link or, with a Caboodle account already, accepts it with their password. Resending gives a new link and the old one stops working. The platform admin and people who are already staff can't be invited.
- The platform admin, and staff given support access, can open any active organization in the app without being a member (support access), where they show as Caboodle Support. There they can do what an Organization Admin can, in the modules that organization has switched on and on every connected brand, including brands from carried-over connections not yet confirmed. Opening an organization is recorded in its activity, and changes made this way are marked as made by Caboodle Support. A suspended organization can't be opened this way.

**Example.** To add a brokerage for a brand, a Caboodle platform admin creates the brokerage and connects it to the brand.

**Related:** 1. Organization, 4. Brand connection, 5. Members and roles, 8. Module

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

## Retailers, banners, stores and distributors

### 10. Retailer

For: everyone. Also called: chain, corporate parent, retailers.

**What it means.** A retailer is the chain or corporate parent that owns stores, such as Sprouts, Publix or Kroger.

**Rules**

- Retailers are shared reference data: every brand sees the same retailers, and only Caboodle's platform admins add or change them.
- A retailer has one or more banners, and its stores belong to those banners.
- A brand's list of retailers shows those with at least one banner linked to one of the brand's distributors today or from a later date; a link that has ended doesn't count.
- A retailer can't be deleted while it has banners.

**Example.** Kroger is a retailer; Fred Meyer and Ralphs are two of its banners.

**Related:** 11. Banner, 12. Store, 13. Region, 17. How retailers, banners and stores connect

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 11. Banner

For: everyone. Also called: store brand, door count, banners.

**What it means.** A banner is a store brand under a retailer: the name on the stores.

**Rules**

- Each banner belongs to exactly one retailer.
- A banner's door count is its number of stores, typed in by Caboodle's platform admins; it isn't counted from the store list.
- Banners are shared reference data, managed by Caboodle's platform admins.
- A banner that stores in the store list use can't be moved to another retailer, so those stores' sales never carry another chain's banner.
- Authorizations, a brand's distributor links and promotion events are all set per banner.
- A banner can't be deleted while it has authorizations or activities.

**Example.** Fred Meyer and Ralphs are banners of the retailer Kroger.

**Related:** 10. Retailer, 12. Store, 17. How retailers, banners and stores connect, 16. A banner's distributor and markup

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 12. Store

For: everyone. Also called: door, ship-to location, store list, stores.

**What it means.** A store is one location of a banner. Caboodle's store list holds every store with its retailer, banner, address and region.

**Rules**

- Each store belongs to one retailer and one of that retailer's banners; a store can't be given another retailer's banner.
- Caboodle's platform admins keep the store list. Stores in distributor files are matched to it, and a new address can add a store for an admin to approve.
- Several stores of one retailer can share an address. A platform admin decides whether every store number a distributor sends there is one store, or each store number is a store of its own.
- In distributor sales, the store is the ship-to customer in the distributor's file, matched to the store list.

**Example.** One Sprouts store in Phoenix is one entry in the store list, under the retailer Sprouts and its banner.

**Related:** 11. Banner, 10. Retailer, 41. Store count and points of distribution, 64. Retailer aliases and UPC mappings

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 13. Region

For: everyone. Also called: regions, retailer region, area.

**What it means.** A region is an area Caboodle uses to group retailers, banners, distribution centers and stores.

**Rules**

- Regions are shared reference data, managed by Caboodle's platform admins.
- A retailer's regions are set retailer by retailer, optionally for one of its banners, so a retailer or a banner can be in several regions.
- Each distribution center is in one region.
- In distributor sales, a line's region is the retailer's region in Caboodle, else one worked out from the store's state, else National.

**Example.** A retailer can be set up in both the West and the Southwest regions.

**Related:** 10. Retailer, 11. Banner, 15. Distribution center

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 14. Distributor

For: everyone. Also called: wholesaler, sub-distributor, delivery method, delivery methods, distributors.

**What it means.** A distributor is a wholesaler that buys a brand's products and ships them from its warehouses to stores, such as KeHE or UNFI. Sub-distributors under a distributor are called delivery methods.

**Rules**

- Distributors are shared reference data, managed by Caboodle's platform admins; a delivery method sits under one top-level distributor, one level deep.
- A brand links the distributors it works with, then their delivery methods; a distributor must be linked before its delivery methods.
- Prices and promotions use the brand's linked delivery methods, and its linked distributors that have none.
- A distributor can't be removed from a brand while the brand has prices for it.

**Example.** A brand links UNFI and the UNFI delivery methods it uses, and sets a list price for each.

**Related:** 15. Distribution center, 16. A banner's distributor and markup, 22. List price, 40. KeHE and UNFI

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 15. Distribution center

For: everyone. Also called: dc, warehouse, distributor warehouse, distribution centers.

**What it means.** A distribution center (DC) is one of a distributor's warehouses.

**Rules**

- Each distribution center belongs to one distributor and one region.
- Distributor sales record the distribution center each shipment left from.
- A distributor's APL is kept per distribution center.

**Example.** A KeHE warehouse that ships to stores in the Northwest is one distribution center.

**Related:** 14. Distributor, 26. Distributor APL, 13. Region

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 16. A banner's distributor and markup

For: everyone. Also called: distributor markup, markup, distributor banner link, which distributor serves a banner.

**What it means.** For each brand, every banner is served by one of the brand's distributors (or delivery methods) at a time, with a markup: the percentage the distributor adds to the brand's case cost when it sells to the retailer. The link has dates, so a banner can move to another distributor from a chosen day.

**Rules**

- The brand sets which distributor serves each banner and the markup; a banner has one distributor for the brand on any day, and the markup can't be negative. A link can start and end on chosen dates, and the brand can see a banner's past links.
- In promotion figures, the retailer's case cost is the brand's case cost plus the markup in effect on the event's start date; take off the case allowances and it is the retailer's net case cost.
- A promotion event takes its distributor from the link in effect on its start date (1 January for an EDLP event), so its price is the brand's list price for that distributor. An approved event can't be saved for a start date when its banner has no distributor that day, and moving its start date can change its distributor and price.
- The brand can move a banner to another distributor from a date: the old link ends the day before and the new one starts that day with its own markup. Approved events at the banner from that day move to the new distributor and take its list price, sandbox events from that day are priced again, and an event with no price there counts as 0.
- A markup change can start from a date, so events before it keep the old markup; without a date it changes the markup of the current link for all its events.
- Lists of the brand's banners and retailers, and the choices when planning a promotion, use today's link, or the next one when a banner has none today.
- A brokerage can record market overviews only at banners linked to the brand this way, by a link that hasn't ended.
- A banner that approved events use with a distributor can be unlinked only with an end date on or after the last of those events' start dates, and the link is kept as history; a link no approved event uses is removed.

**Example.** A brand links a Sprouts banner to KeHE with a 25% markup, so a $36.00 case costs Sprouts $45.00 before allowances.

**Related:** 11. Banner, 14. Distributor, 22. List price, 33. Allowances, 27. How a product connects to banners, retailers and distributors

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 17. How retailers, banners and stores connect

For: everyone. Also called: retail structure, retailer hierarchy, banners and stores.

**What it means.** Caboodle's retail map has three levels: a retailer (the chain) has banners (its store brands), and each banner has stores.

**Rules**

- A banner belongs to one retailer, and a store to one banner (and so to that retailer).
- A banner's door count is its number of stores.
- Brands deal with retailers banner by banner: authorizations, a banner's distributor and promotion events are set per banner, and a retailer's figures add up its banners.
- Regions group retailers and banners by area, and a banner can be in several regions.

**Example.** Kroger (the retailer) has the banner Ralphs, and one Ralphs store in Los Angeles is a store.

**Related:** 10. Retailer, 11. Banner, 12. Store, 13. Region

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 18. Retailer promo rules

For: everyone. Also called: promo rules, promotion rules, retailer rules.

**What it means.** Retailer promo rules are reference notes on how a retailer runs promotions, per retailer, banner and region: its new item policy, AD and TPR fees, promotion length, minimum allowance and off-shelf requirements, and whether it accepts off-invoice, MCB and scan allowances.

**Rules**

- They are notes for planning: no calculation or check in Caboodle uses them.
- They are shared reference data, not one brand's.

**Example.** A retailer's rule for one banner and region might say promotions run four weeks and it accepts scan allowances.

**Related:** 10. Retailer, 33. Allowances, 34. Promotion fees

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

## Products, prices and authorizations

### 19. Product

For: everyone. Also called: sku, item, product specification, upc, products.

**What it means.** A product is one item a brand sells, identified by its UPC. Its specification holds the name, UPC, case UPC, size, case pack and dimensions, its category, and the KeHE and UNFI item codes.

**Rules**

- A product belongs to one brand, and its UPC is unique within the brand; another brand can use the same UPC.
- A product needs a name, a UPC, a case pack and a category.
- A product has no status of its own: its status is set banner by banner, by its authorization at each banner.
- A new product gets a Not Active authorization at every banner that exists then, and an empty list price for each of the brand's distributors.
- Changing a product's case pack recalculates its KeHE cases in the brand's distributor sales.
- Changing a product's category keeps its list prices; they move to the new category.
- The KeHE and UNFI item codes are stored and shown only; distributor sales match products by UPC.

**Example.** A 4-pint pack of strawberry ice cream with its own UPC and a case pack of 6.

**Related:** 20. Product category, 21. Cases, units and case pack, 22. List price, 24. Authorization, 27. How a product connects to banners, retailers and distributors

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 20. Product category

For: everyone. Also called: category, categories, product categories.

**What it means.** A product category is the brand's own grouping of its products, used in promotions and reports.

**Rules**

- Categories belong to one brand, and a category's name is unique within the brand.
- Each product has one category; a promotion event needs one, and a product without a category can't go on a promotion.
- A category can't be deleted while products or prices use it.
- It isn't the category of a category review, which is typed text about a retailer's review, and SPINS data uses SPINS's own categories.

**Example.** A brand might group its products into Mochi, Pints and Novelties.

**Related:** 19. Product, 48. Category review, 46. SPINS Item Ranking

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 21. Cases, units and case pack

For: everyone. Also called: case, cases, unit, units, case pack, each, eaches, pack.

**What it means.** A unit (an each) is one sellable item; a case is the shipping unit that holds a product's case pack of units.

**Rules**

- Cases = units ÷ case pack, and units = cases × case pack, using the product's case pack in Caboodle.
- KeHE files report units, so Caboodle works out KeHE cases from the case pack; UNFI files report cases.
- A product's case price is its unit list price × its case pack.

**Example.** With a case pack of 12, 240 units shipped are 20 cases.

**Related:** 19. Product, 22. List price, 40. KeHE and UNFI

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 22. List price

For: everyone. Also called: price list, unit price, case price, price in effect, valid from, case cost.

**What it means.** A product's list price is what the brand charges per unit through a distributor, from a valid-from date. A case costs the list price × the case pack.

**Rules**

- A list price is set per product and distributor (or delivery method) and starts on its valid-from date; there is one price per product, distributor and date, and it can't be negative.
- The distributor must be one of the brand's linked distributors.
- The price in effect on a day is the one with the latest valid-from date on or before that day. A promotion event uses the price in effect on its start date for the distributor its banner is linked to on that date, or 0 when there is none.
- Saving a price re-prices the brand's approved and sandbox events for that product and distributor that start on or after its valid-from date.
- A price import works like adding prices one by one: a row with a new valid-from date for its product and distributor adds a new price and re-prices those events; a row with the same product, distributor and valid-from date as an existing price only changes that price's amount and re-prices nothing.
- Changing a price's valid-from date adds a new price instead of moving the old one.

**Example.** A price of $3.00 a unit through KeHE from 1 March means a case of 12 costs $36.00 from that day.

**Related:** 19. Product, 23. List price, wholesale cost and shelf price, 16. A banner's distributor and markup, 31. Promotion event

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 23. List price, wholesale cost and shelf price

For: everyone. Also called: shelf price, srp, suggested retail price, three prices, retail price.

**What it means.** Three prices are easy to mix up. The list price is what the brand charges the distributor per unit. The wholesale cost is what the distributor charges, recorded per warehouse in its APL. The shelf price is what shoppers pay in the store.

**Rules**

- The brand sets its list prices, brokers record distributors' wholesale costs, and the retailer sets the shelf price.
- In promotions, the shelf price is the unit SRP typed on each event; with the retailer's cost it gives the retailer's margin. Caboodle never works out a shelf price from the list price.
- Promotion figures use the list price and the banner's markup, not the wholesale cost.
- SPINS ARP is the average price shoppers actually paid, from scan data.

**Example.** A unit listed at $3.00 might have a wholesale cost of $3.60 and an SRP of $5.99.

**Related:** 22. List price, 26. Distributor APL, 16. A banner's distributor and markup, 47. ARP and ACV

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 24. Authorization

For: everyone. Also called: banner authorization, banner sku, product status, retail apl, sku status, authorized, authorizations.

**What it means.** An authorization is a product's status at one banner, with its active and discontinued dates.

**Rules**

- There is one authorization per brand, banner and product, with one of seven statuses: Active, Pending, Commit, Approved, Not Active, Declined or Discontinued.
- The active date is kept when the status is Active, and the discontinued date when it is Discontinued. In promotion figures the product's year at the banner starts on its active date and ends the day before its discontinued date.
- Brand users set authorizations, a brokerage's market overviews also move them, and every new product starts as Not Active at each banner that exists then.
- A product can go on a promotion at a banner only when it has an authorization there (in any status) and the banner is linked to a distributor on the event's start date; the event takes that distributor.
- An authorization used by a sandbox promotion can't be deleted, and a banner with authorizations can't be deleted.
- Brands see authorizations in Retail Reports and the Sales Tracker; brokers see them as the Retail APL.

**Example.** A product can be Active at one banner, Pending at another and Not Active at a third.

**Related:** 19. Product, 51. Market overview, 25. Authorized vs shipping, 27. How a product connects to banners, retailers and distributors

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 25. Authorized vs shipping

For: everyone. Also called: authorized but not shipping, authorization and shipments.

**What it means.** An authorization is the status people record for a product at a banner; shipments are what distributors actually delivered to the banner's stores. The two can disagree.

**Rules**

- Caboodle doesn't update one from the other: authorizations change only when people (or brokerage market overviews) change them, and shipments come from distributor files.
- Ask Caboodle answers the two separately: authorization questions from the authorizations, shipping questions from distributor sales.

**Example.** A new item authorized at a banner in June may show its first shipments to that banner's stores in August.

**Related:** 24. Authorization, 39. Distributor sales (shipments), 51. Market overview

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 26. Distributor APL

For: everyone. Also called: apl, approved product list, wholesale cost, distributor item code.

**What it means.** A distributor's APL (approved product list) lists the products a distributor warehouse carries, with the distributor's item code and its wholesale case and unit cost.

**Rules**

- There is one line per distribution center and UPC, tied to a brand through the UPC of the brand's product.
- Brokers keep it; importing a file again overwrites the lines for the same warehouse and UPC.
- Promotion figures don't use the wholesale cost.
- It isn't the Retail APL, which is the list of a product's authorizations at banners.

**Example.** One KeHE warehouse's APL line for a product gives KeHE's item code and its wholesale cost per case and per unit.

**Related:** 15. Distribution center, 23. List price, wholesale cost and shelf price, 24. Authorization

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |

### 27. How a product connects to banners, retailers and distributors

For: everyone. Also called: product connections, product and banner, product and retailer, product and distributor, where a product is sold.

**What it means.** A product reaches retailers and distributors through a few links: its authorization at each banner, the brand's distributor for each banner, its list prices per distributor, and the distributors' warehouse lists.

**Rules**

- Product and brand: a product belongs to one brand and one of the brand's categories.
- Product and distributor: the brand links its distributors and delivery methods, and sets the product's list price for each.
- Product and banner: the product has an authorization at each banner (its status there), and the brand links each banner to one distributor at a time, with a markup; the link has dates, so a banner can move to another distributor.
- Product and retailer: only through the retailer's banners; there is no direct link between a product and a retailer.
- Product and distribution center: through the distributor's APL, matched by UPC.
- In a promotion event they meet: one product, at one banner of a retailer, through the distributor linked to the banner on the event's start date, at that distributor's list price in effect on that date.
- In distributor sales, a shipment line is matched to the product by its UPC (or a UPC mapping Caboodle has made) and to a store, which gives its banner and retailer.

**Example.** An item authorized Active at Ralphs, whose banner the brand links to KeHE, is priced on a Ralphs promotion at the brand's KeHE list price, and the retailer's cost adds the markup.

**Related:** 19. Product, 24. Authorization, 16. A banner's distributor and markup, 22. List price, 26. Distributor APL, 39. Distributor sales (shipments)

| Keep / Change / Drop | Your correction | How your clients say it |
|---|---|---|
| | | |
