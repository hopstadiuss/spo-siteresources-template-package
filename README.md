# SharePoint Online Start Page Template Package

This package exports a modern SharePoint Online start page from a source site and reapplies it to other sites by using PnP PowerShell.

## What is included

- `Export-StartPageTemplate.ps1` - Exports a reusable PnP site template from a source site
- `Apply-StartPageTemplate.ps1` - Applies the template to one or more target sites
- `Validate-Prerequisites.ps1` - Verifies PowerShell and PnP prerequisites
- `config/settings.json` - Package settings
- `data/sites.csv` - Target site inventory and per-site token values
- `templates/` - Store the exported `.pnp` template here
- `assets/` - Store shared images and files here
- `docs/architecture-diagram.py` - Python source for the architecture diagram (mingrammer/diagrams + Graphviz)
- `docs/architecture-diagram.png` - Rendered architecture diagram

## Recommended operating model

1. Create and maintain one reference site with the approved start page.
2. Export the template from that site.
3. Store the exported template in source control.
4. Keep all shared images in the `assets` folder.
5. Maintain the target site list in `data/sites.csv`.
6. Apply the template in a controlled admin run.

## Prerequisites

- PowerShell 7 recommended
- PnP.PowerShell installed
- SharePoint Online Site Owner or higher on source and target sites
- Interactive sign-in allowed

Install PnP PowerShell:

```powershell
Install-Module PnP.PowerShell -Scope CurrentUser
```

## Folder structure

```text
spo-siteresources-template-package/
|-- Export-StartPageTemplate.ps1
|-- Apply-StartPageTemplate.ps1
|-- Validate-Prerequisites.ps1
|-- README.md
|-- config/
|   `-- settings.json
|-- data/
|   `-- sites.csv
|-- templates/
|   `-- startpage-template.pnp
|-- assets/
|   |-- logo.png
|   `-- banner.jpg
`-- docs/
    |-- architecture-diagram.py
    `-- architecture-diagram.png
```

## Regenerating the architecture diagram

The diagram is produced from `docs/architecture-diagram.py` using [mingrammer/diagrams](https://diagrams.mingrammer.com/).

```powershell
# One-time prerequisites
pip install diagrams
# And install Graphviz so that the 'dot' binary is on your PATH:
# Windows: winget install Graphviz.Graphviz
# macOS:   brew install graphviz

# Regenerate
cd docs
python architecture-diagram.py
# Writes architecture-diagram.png next to the script.
```

## Export the template

Design your start page on a reference site first.

```powershell
.\Export-StartPageTemplate.ps1 -SourceSiteUrl "https://contoso.sharepoint.com/sites/reference" -OutputFolder ".\templates" -TemplateFileName "startpage-template.pnp" -Force
```

The template export uses PnP provisioning. The resulting `.pnp` file is portable and can include files if those handlers are selected.

## Prepare tokenized content

For reusable text, place placeholder values in the source page before export, such as:

- `%%SiteTitle%%`
- `%%WelcomeMessage%%`
- `%%ContactEmail%%`
- `%%logo.png%%`
- `%%banner.jpg%%`

After deployment, the script replaces those tokens inside text web parts based on CSV values and uploaded asset URLs.

## Apply to target sites

1. Put the exported template in `templates/startpage-template.pnp`
2. Add shared files to `assets/`
3. Update `data/sites.csv`
4. Run:

```powershell
.\Apply-StartPageTemplate.ps1 -TemplatePath ".\templates\startpage-template.pnp" -SitesCsvPath ".\data\sites.csv" -LocalAssetsPath ".\assets" -ConfigPath ".\config\settings.json" -SetStartPage
```

## Dry run

```powershell
.\Apply-StartPageTemplate.ps1 -WhatIfMode
```

## Governance notes

- Keep one content owner for the reference page.
- Use change control before re-exporting the template.
- Test in a sandbox site collection before broader rollout.
- Prefer centrally approved web parts and centrally managed assets.
- Store the package in Git or another controlled repository.

## Limitations

- Some modern web part configurations are easier to preserve through export/import than through post-deployment editing.
- Dynamic content that depends on the target site's own libraries or permissions may still need manual validation.
- Token replacement in this package is focused on text web parts. Extend the script if you need structured JSON updates for specific web parts.

## Suggested next step

Add this package to a repository and run it from an admin workstation or CI/CD runner that supports interactive or certificate-based PnP authentication.

## License

Released under the [MIT License](./LICENSE).

## Author

Staffan Hopstadius — Solution Architect, Microsoft 365 / SharePoint / Azure. Delivered through [Voitheia AB](https://voitheia.se).
Connect on [LinkedIn](https://www.linkedin.com/in/staffan-hopstadius-2566a67/).
