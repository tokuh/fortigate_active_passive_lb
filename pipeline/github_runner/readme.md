1. Die beiden fertigen Workflows
Variante A: Branch main

📄
github-hosted-oidc-main.yml

Verwendet dein Federated Credential:

repo:tokuh@72805575/fortigate_active_passive_lb@1492675686:ref:refs/heads/main
GitHub-hosted Runner: ubuntu-latest
Start: Manuell über GitHub Actions
Branch: main
Authentifizierung: OIDC über die Managed Identity
Prüfung: az account show
Variante B: Environment prod

📄
github-hosted-oidc-prod.yml

Verwendet dein zweites Federated Credential:

repo:tokuh@72805575/fortigate_active_passive_lb@1492675686:environment:prod

Identische Konfiguration, allerdings mit:

environment: prod

Diese eine Zeile ist der entscheidende Unterschied.

Dadurch stellt GitHub einen OIDC-Token mit dem Environment-Subject aus, anstatt den Branch-Subject zu verwenden.

2. GitHub vorbereiten

Lege beide Dateien in deinem Repository tokuh/fortigate_active_passive_lb ab:

.github/workflows/
├── github-hosted-oidc-main.yml
└── github-hosted-oidc-prod.yml

Anschließend unter:

Settings → Secrets and variables → Actions → Variables

diese drei Werte hinterlegen:

Variable	Wert
AZURE_CLIENT_ID	Client ID deiner User Assigned Managed Identity
AZURE_TENANT_ID	Microsoft Entra Tenant ID
AZURE_SUBSCRIPTION_ID	Azure Subscription ID

Für die Environment-Variante zusätzlich unter Settings → Environments das Environment prod konfigurieren.

Ich empfehle dort, ausschließlich Deployments vom Branch main zuzulassen.

3. Beide Varianten testen

Unter GitHub:

Actions öffnen.
Azure OIDC - Branch main auswählen.
Run workflow auf main starten.
Prüfen, ob azure/login@v3 erfolgreich ist.
Anschließend Azure OIDC - Environment prod starten.

Bei erfolgreicher Anmeldung zeigen beide Workflows die verwendete Azure Subscription und Tenant ID an.

Was wird dabei verändert?

Nichts in deiner Azure-Infrastruktur.

Die Workflows melden sich lediglich bei Azure an und lesen anschließend den aktuellen Subscription-Kontext aus.

4. Der wichtigste Unterschied
Eigenschaft	Branch main	Environment prod
GitHub-hosted Runner	✅	✅
Managed Identity	✅	✅
OIDC ohne Secret	✅	✅
GitHub Environment	Nein	Ja
Freigabe über Required Reviewers	Nein	Optional
Zugriff auf Azure	Gemäß RBAC	Gemäß RBAC

Wichtig: Wenn beide Federated Credentials an derselben Managed Identity hängen, besitzen beide Workflows dieselben Azure-RBAC-Berechtigungen.

Das Environment prod ermöglicht zusätzliche Freigaberegeln, stellt aber keine eigenständige Azure-Berechtigungsgrenze dar.

Review – Fehler, Unsicherheiten und offene Punkte
Validiert: Beide YAML-Dateien wurden erfolgreich mit einem YAML-Parser eingelesen.
Nicht getestet: Die tatsächliche Anmeldung bei Azure.
Voraussetzung: Beide Federated Credentials müssen an der Managed Identity hinterlegt sein, deren Client ID du verwendest.
Voraussetzung: GitHub muss die von dir angegebenen immutable OIDC Subjects ausstellen.

Meine Empfehlung: Teste zuerst die main-Variante und anschließend prod. Wenn beide erfolgreich sind, ist die OIDC-Anbindung für beide Szenarien grundsätzlich funktionsfähig.