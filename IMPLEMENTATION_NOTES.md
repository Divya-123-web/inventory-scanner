## 11. Testing

All tests below were run on a real device: OPPO CPH2333, Android 13. Only results that were actually observed are marked Pass. Screenshots are in the `screenshots/` folder. Where a result was observed but its screenshot is not saved in the repository, the Evidence column says so.

| # | Test case | Expected | Actual | Status | Evidence |
|---|-----------|----------|--------|--------|----------|
| 1 | Add product | Product saved and listed | Products added and shown in the list and in activity | Pass | `11_dashboard_activity.jpg` |
| 2 | Duplicate product ID | Rejected with a message | "A product with ID "P-1001" already exists." | Pass | Observed on device, screenshot not saved |
| 3 | Edit product | Changes saved | Steel Ink Pen price changed to ₹375.00, "Product updated" shown | Pass | `09_edit_product.jpg` |
| 4 | Delete product | Confirmation, then removal | Dialog shown, "Product deleted", item gone from list | Pass | `10a_delete_confirm.jpg`, `10b_delete_done.jpg` |
| 5 | Search and filter | Matching items only | "pen" shows 2 pens; "xyz" shows "No matching products" | Pass | `03_search_pen.png`, `03b_search_no_result.png` |
| 6 | Increase stock | Quantity increases and is saved | +10 changed stock from 3 to 13 | Pass | `11_dashboard_activity.jpg` |
| 7 | Decrease stock and low-stock warning | Quantity decreases, warning below limit | 20 to 3, Low stock warning shown | Pass | `11_dashboard_activity.jpg` |
| 8 | Negative stock blocked | Error, stock unchanged | "Not enough stock. Available: 3, requested: 10." Stock stayed 3 | Pass | `01_negative_stock_blocked.png` |
| 9 | Scan valid QR codes | Product details open | Scanned codes opened product details | Pass | Observed on device, screenshot not saved |
| 10 | Scan unknown QR (P-9999) | "Product not found" dialog | Dialog with Scan again / Add product | Pass | Observed on device, screenshot not saved |
| 11 | Scan invalid QR | Clear error message | `hello@#$%` gave "not a valid product code"; web link gave "web link, not a product code" | Pass | `06_scan_invalid_chars.png`, `06b_scan_web_link.png` |
| 12 | Manual entry fallback | Opens product by ID | `P-1001` opened Notebook A5 | Pass | `07_manual_entry.png`, `07a_manual_entry_dialog.png` |
| 13 | Persistence after restart | Data and history remain | Products, stock and history remained after app restart | Pass | Observed on device, screenshot not saved |
| 14 | Camera permission | Request shown, no crash | Android permission dialog shown, "Don't allow" chosen, app did not crash | Partial | `08a_permission_request.jpg` |
| 15 | Unit tests (QR parsing) | All pass | `+15: All tests passed!` | Pass | Terminal output |

### Not tested or partly tested

- Camera permission denied: the request dialog was captured, but the screen shown after "Don't allow" was not captured.
- Delete dialog Cancel button: only the Delete path was tested.
- Database error handling: the error screen path was not triggered on the device.
- Which QR format (prefixed or JSON) produced which product result was not recorded in a saved screenshot.

### Known limitation

The scanner keeps detecting QR codes while the "Product not found" dialog is open. If another invalid QR is in view, an error message can appear behind the dialog. This does not affect stock or stored data.