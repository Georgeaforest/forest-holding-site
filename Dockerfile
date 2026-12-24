# forestholding.gr — ίδια εικόνα για live (main) και staging (branch staging).
# Η διαφορά live/staging βγαίνει από το Host (βλ. deploy/nginx.conf), όχι από build arg.
FROM nginx:1.31-alpine

RUN rm -rf /usr/share/nginx/html/* /etc/nginx/conf.d/*
COPY deploy/nginx.conf /etc/nginx/conf.d/site.conf

# Μόνο τα αρχεία του site (όχι .git, CNAME, Dockerfile, deploy/).
COPY *.html robots.txt sitemap.xml style.css script.js /usr/share/nginx/html/
COPY el/ /usr/share/nginx/html/el/
COPY images/ /usr/share/nginx/html/images/

EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s --retries=3 CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
