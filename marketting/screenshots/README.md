# Smart Inventory System screenshots

| View | Route | Viewport | Caption |
| --- | --- | --- | --- |
| [Dashboard](dashboard-desktop.png) | `/dashboard` | 1800 × 1000 | See inventory totals, low-stock products, and recent stock movements. |
| [Inventory](inventory-desktop.png) | `/inventory` | 1800 × 1000 | Check on-hand quantities by product and location. |
| [Products](products-desktop.png) | `/products` | 1800 × 1000 | See SKUs, categories, suppliers, and reorder points in the product catalog. |
| [Mobile marketplace](marketplace-mobile.png) | `/` | 390 × 844 | Search for products, services, and merchants from the public marketplace. |

Captured November 23, 2026, from revision `ac38e19` in headless Chrome using the local demo database. The demo Surface Mouse reorder point was set to 120 to show the dashboard’s low-stock state. The mobile capture shows the public marketplace because the back-office sidebar crowds out dashboard content at this viewport.

## Recreate the captures

Start a local copy of the app with demo data from [the Rails seed file](../../db/seeds.rb). To reproduce the low-stock alert, edit demo SKU `MXM-00001` and set its reorder point to 120. Use the seeded inventory admin and supply its demo password through `DEMO_SEED_CREDENTIAL`. With Node.js 22 or later and Chrome installed, run from the repository root.

```powershell
$env:DEMO_EMAIL = 'admin@inventory.com'
node marketting/screenshots/capture.mjs 'C:\Program Files\Google\Chrome\Application\chrome.exe' http://127.0.0.1:3000
```

The capture script signs in using Chrome and writes PNGs alongside this guide.
