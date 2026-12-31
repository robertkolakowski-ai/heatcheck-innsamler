# Innsamleren på VPS-en

Observasjonene startes av systemd på VPS-en, ikke av cron-job.org. Da stopper de
ikke når GitHub slår av arbeidsflytene eller når pirkingen faller ut, slik det
skjedde 2. desember 2026. Timesjobben i `.github/workflows/observasjon.yml` står
igjen som reserve.

Repoet er offentlig og skal **aldri** bruke Actions-runneren på VPS-en. Derfor
systemd, og derfor en egen bruker uten tilgang til databasenøkkelen.

## Oppsett (som root)

```bash
bash vps/oppsett.sh
systemctl start innsamler-observasjon.service
journalctl -u innsamler-observasjon.service -n 20 --no-pager
```

Loggen skal slutte med `[obs] base: N rad(er) skrevet.`

Koden i `/opt/innsamler` følger `main` og hentes hvert 10. minutt. Endres filene
i `vps/`, må `oppsett.sh` kjøres på nytt.

## Slå av

```bash
systemctl disable --now innsamler-observasjon.timer
```
