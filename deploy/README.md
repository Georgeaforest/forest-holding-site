# forestholding.gr στον personal-01 (Coolify)

Ίδια εικόνα (`Dockerfile`, nginx 1.31-alpine) για δύο εφαρμογές:

| Εφαρμογή | Branch | Domains |
|---|---|---|
| forest-site-staging | `staging` | `https://staging.forestholding.gr` |
| forest-site | `main` | `https://forestholding.gr,https://www.forestholding.gr` |

Το staging ή το live το καθορίζει το **Host**, όχι κάποια μεταβλητή (`deploy/nginx.conf`):
- `forestholding.gr`: κανονικά, με το `robots.txt` του repo και χωρίς `X-Robots-Tag`.
- `www.forestholding.gr`: μόνο 301 στο apex, κι αυτό χωρίς `X-Robots-Tag`.
- οποιοδήποτε άλλο host: `X-Robots-Tag: noindex, nofollow` σε κάθε απάντηση και `robots.txt` = `Disallow: /`.

Έτσι καμία ξεχασμένη ρύθμιση δεν μπορεί να βάλει noindex στο live.

Το www ανακατευθύνεται στο apex με 301 από τον ίδιο τον nginx. Το http→https το κάνει ο Traefik.

## Νέα εφαρμογή στο Coolify (UI, ~2 λεπτά)

Το token `forest-deploy` δεν μπορεί να φτιάξει εφαρμογές, άρα αυτό γίνεται από το UI.

1. **Projects → Forest → production → + New**.
2. **Public Repository** (το repo είναι δημόσιο, δεν χρειάζεται GitHub App).
   Repository URL: `https://github.com/Georgeaforest/forest-holding-site` → **Check repository**.
3. Branch: `staging` (για το live: `main`) · Build Pack: **Dockerfile** · Base Directory: `/` · **Continue**.
   Server: **personal-01**, αν ρωτήσει.
4. Στη σελίδα **Configuration → General**:
   - Name: `forest-site-staging` (για το live: `forest-site`). Η περιγραφή δεν δέχεται «—».
   - Domains: όπως στον πίνακα πάνω.
   - Direction: **Allow www & non-www**. Το 301 το κάνει ήδη ο nginx· με άλλη επιλογή θα γίνει διπλό redirect.
   - Ports Exposes: `80`.
   - **Save**.
5. **Advanced → Auto Deploy: off**. Τα deploy γίνονται μόνο με API από τον Admin.
6. **Μη** πατήσεις Deploy. Στείλε στον Admin το uuid από τη διεύθυνση της σελίδας (`…/application/<uuid>`) και το deploy το κάνει εκείνος.

## Κατάσταση (25/12/2026): ΜΕΤΑΦΕΡΘΗΚΕ

Οι NS είναι πλέον Cloudflare (`lady` / `yoxall.ns.cloudflare.com`). Apex, www και staging είναι **Proxied** προς το
personal-01 (SSL Full (strict), πιστοποιητικό Origin στον Traefik). Live από το `main`, staging από το `staging`.

Εγγραφές όπως τις δίνει το `dig @lady.ns.cloudflare.com` στις 25/12/2026 (TTL 300):

```
forestholding.gr / www / staging / my / invoiceflow / coolify
                         A    104.21.50.82, 172.67.159.124   (proxied, + AAAA του Cloudflare)
forestholding.gr.        MX   1 smtp.google.com.
forestholding.gr.        TXT  "v=spf1 include:_spf.google.com ~all" (+ google-site-, openai-, anthropic-domain-verification)
google._domainkey        TXT  "v=DKIM1;k=rsa;p=…"
```

Από το Mac, μέτρα με `dig @lady.ns.cloudflare.com <όνομα>` και `curl --resolve <host>:443:104.21.50.82 …`, όχι με το
σκέτο όνομα. Η τοπική μνήμη DNS κράτησε για ώρες τις παλιές τιμές (www/staging → 2.31.42.62).

Κανόνας WAF στο Cloudflare: μπλοκάρει bots (UA με bot/crawl/spider/gpt) σε όλα τα υποδομένια εκτός από το
apex και το www. Άρα το staging δίνει 403 σε τέτοια εργαλεία. Αυτό είναι σωστό.

Το GitHub Pages μένει ρυθμισμένο (custom domain + αρχείο `CNAME`) μέχρι να σταθεροποιηθεί, ως εφεδρεία.

### ΕΠΙΣΤΡΟΦΗ στο GitHub Pages (Cloudflare → DNS, ≤5΄)

1. Apex: οι εγγραφές A γίνονται αυτές, **DNS only** (γκρι σύννεφο), TTL Auto/300:
   `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`.
2. www: `CNAME georgeaforest.github.io` (**DNS only**).
   Με DNS only φεύγουν και οι AAAA του Cloudflare, όπως πριν (το Pages δεν είχε AAAA).
3. Ο κανόνας WAF μπορεί να μείνει όπως είναι: δεν αφορά apex/www, και σε DNS only δεν εφαρμόζεται ούτως ή άλλως.
4. Δεν αγγίζονται MX, TXT, DKIM, my, invoiceflow, coolify, staging.
5. Επαλήθευση:
   - `dig @lady.ns.cloudflare.com forestholding.gr A` → 185.199.x.153
   - `curl -sI https://forestholding.gr/` → `server: GitHub.com`
   - www → 301
   Το Pages δεν έχει πειραχτεί, οπότε σερβίρει αμέσως με το δικό του πιστοποιητικό. Το HSTS (1 έτος, χωρίς
   includeSubDomains) δεν εμποδίζει, γιατί και το Pages είναι σε https.

## Ροή αλλαγών μετά

αλλαγή → branch `staging` → deploy staging (API, Admin) → ο Γιώργος βλέπει → «ναι» → merge στο `main` → deploy live (API, Admin).

Όσο το Pages μένει ενεργό, κάθε push στο main ενημερώνει και το Pages.
