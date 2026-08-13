# OrbitBills Flutter — full local POS (v2)

Flutter rewrite of OrbitBills / TechSerenia (from Capacitor + Web repos).

**Local SQLite only · offline-first · no server required**

## Logins

| Role | Email | Password |
|------|--------|----------|
| Admin | admin@techserenia.com | TechSerenia@2026 |
| Billing | billing@techserenia.com | TechSerenia@2026 |
| Accountant | accountant@techserenia.com | TechSerenia@2026 |
| Master | orbitbills@techserenia.com | TechSerenia@2026 |

## Modules (complete for day-to-day use)

- Auth + roles (Admin / Billing / Accountant)
- Products CRUD + **variants** + weight units
- Clients CRUD
- Billing POS (cart, cash/UPI, stock, **Hold**, **Quote**, coupons)
- Invoices (list, layout-aware detail, mark paid)
- **Invoice layout designer** (reorder blocks, paper A4/80mm/58mm, brand, footer)
- Cash shift + drawings + UPI accounts
- Quotations + Returns + Price lists
- GST summary, B2B/B2C, **GSTR-1 JSON export**
- **Analytics charts** (7-day revenue, status pie, tax bars)
- **Local notifications** (due invoices + low stock)
- Backup / Restore (JSON)

## Run

```bash
unzip OrbitBillsFlutter.zip
cd OrbitBillsFlutter
flutter create . --project-name orbit_bills
flutter pub get
flutter run
```

### Android release APK
```bash
flutter build apk --release
```

### Notifications (Android)
After `flutter create`, the default launcher icon is used for alerts.  
On first launch the app requests notification permission.

## Notes

- Data lives in `orbitbills.db` on the device.
- Not published to GitHub — you deploy.
- Invoice designer is **block-based** (mobile-friendly): reorder + show/hide + paper size.  
  Free-form pixel drag from the web canvas is not used; layout still controls what appears on invoice detail.
