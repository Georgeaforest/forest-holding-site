# forestholding.gr στον personal-01 (Coolify)

Ίδια εικόνα (`Dockerfile`, nginx 1.31-alpine) για δύο εφαρμογές:

| Εφαρμογή | Branch | Domains |
|---|---|---|
| forest-site-staging | `staging` | `https://staging.forestholding.gr` |
| forest-site | `main` | `https://forestholding.gr,https://www.forestholding.gr` |

Το staging ή το live το καθορίζει το **Host**, όχι κάποια μεταβλητή (`deploy/nginx.conf`):
- `forestholding.gr`: κανονικά, με το `robots.txt` του repo και χωρίς `X-Robots-Tag`.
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

## STAGING: DNS (papaki), αγγίζει μόνο το staging

Νέα εγγραφή: `staging` · τύπος **A** · τιμή `2.31.42.62` · TTL 300.

Τίποτα άλλο δεν αλλάζει. Μόλις απαντήσει το DNS, ο Traefik παίρνει πιστοποιητικό Let's Encrypt (HTTP-01) μόνος του.

Έλεγχος:
- `dig +short staging.forestholding.gr` → `2.31.42.62`
- `curl -sI https://staging.forestholding.gr/`: 200, `X-Robots-Tag: noindex, nofollow`, πιστοποιητικό Let's Encrypt.
- `curl -s https://staging.forestholding.gr/robots.txt` → `Disallow: /`
- `curl -sI http://staging.forestholding.gr/` → 301 προς https.

## LIVE: μετάβαση (μόνο με πράσινο φως)

### Εγγραφές DNS σήμερα (dns1/dns2.papaki.gr, 24/12/2026)

```
forestholding.gr.            3600 IN A     185.199.108.153
forestholding.gr.            3600 IN A     185.199.109.153
forestholding.gr.            3600 IN A     185.199.110.153
forestholding.gr.            3600 IN A     185.199.111.153
www.forestholding.gr.        3600 IN CNAME georgeaforest.github.io.
forestholding.gr.            3600 IN MX    1 smtp.google.com.
forestholding.gr.            3600 IN TXT   "v=spf1 include:_spf.google.com ~all"
forestholding.gr.            3600 IN TXT   "google-site-verification=…" (+ openai-, anthropic-domain-verification)
google._domainkey.forestholding.gr. 3600 IN TXT "v=DKIM1;k=rsa;p=…"
invoiceflow.forestholding.gr. 3600 IN A    2.31.42.62
my.forestholding.gr.         3600 IN A     2.31.42.62
NS dns1.papaki.gr, dns2.papaki.gr · χωρίς AAAA, CAA, _dmarc
```

**Αλλάζουν ΜΟΝΟ** το apex A και το www. Δεν αγγίζονται τα MX, SPF/TXT, DKIM, invoiceflow και my.

### Βήματα

0. Πριν από όλα: merge `staging` → `main` (fast-forward), ώστε το main να έχει το `Dockerfile`. Χτίζεται η εφαρμογή `forest-site` και γίνεται deploy από τον Admin.
   Δοκιμή πριν το DNS, με `-k` γιατί μέχρι τη μετάβαση ο Traefik δείχνει το δικό του προσωρινό πιστοποιητικό:
   `curl -k --resolve forestholding.gr:443:2.31.42.62 -sI https://forestholding.gr/`
   `curl -k --resolve www.forestholding.gr:443:2.31.42.62 -sI https://www.forestholding.gr/el/` → 301 στο apex.
   Live δεν πρέπει να έχει `X-Robots-Tag`.
1. **≥1 ώρα πριν:** TTL του apex A και του www από 3600 σε **300**. Δεν αλλάζει τιμή, άρα ο κίνδυνος είναι μηδενικός.
2. **Μετάβαση:**
   - σβήνονται οι 4 A του apex και μπαίνει `A 2.31.42.62` (TTL 300)
   - www: `CNAME georgeaforest.github.io.` → `A 2.31.42.62` (TTL 300)
3. **Επαλήθευση (≤5΄):**
   - `dig @dns1.papaki.gr forestholding.gr A` και `dig @1.1.1.1 …`
   - ο ίδιος πίνακας curl με το Pages: status, Location, Content-Type, Cache-Control, gzip
   - πιστοποιητικό Let's Encrypt (`openssl s_client -connect forestholding.gr:443 -servername forestholding.gr`)
   - το www κάνει 301
   - το MX/TXT/DKIM δίνουν την ίδια έξοδο με πριν (diff)
   Για 1–2 λεπτά μέχρι να βγει το πιστοποιητικό, ο browser μπορεί να δείξει προειδοποίηση.
4. Το GitHub Pages **μένει ενεργό** (ρύθμιση custom domain + αρχείο `CNAME`) μέχρι να σταθεροποιηθεί.

### ΕΠΙΣΤΡΟΦΗ (≤5΄ χάρη στο TTL 300)

Στο papaki επαναφέρονται αυτούσιες οι εγγραφές:

```
forestholding.gr.      A     185.199.108.153
forestholding.gr.      A     185.199.109.153
forestholding.gr.      A     185.199.110.153
forestholding.gr.      A     185.199.111.153
www.forestholding.gr.  CNAME georgeaforest.github.io.
```

Το Pages δεν έχει πειραχτεί, οπότε σερβίρει αμέσως. Το HSTS (1 έτος, χωρίς includeSubDomains) δεν εμποδίζει την επιστροφή, γιατί και το Pages είναι σε https.

## Ροή αλλαγών μετά

αλλαγή → branch `staging` → deploy staging (API, Admin) → ο Γιώργος βλέπει → «ναι» → merge στο `main` → deploy live (API, Admin).

Όσο το Pages μένει ενεργό, κάθε push στο main ενημερώνει και το Pages.
