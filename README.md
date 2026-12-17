# OKConsent Consent Banner and Consent Mode

A Google Tag Manager tag template for [OKConsent](https://okconsent.com). It
sets Google Consent Mode's defaults before other tags run and loads your site's
OKConsent cookie banner. When a visitor decides, the banner passes the choice
to Google's tags through Consent Mode.

**Websites in Germany: put OKConsent's script directly in the page instead.**
Loaded through Tag Manager, the banner starts later than a script at the top of
`<head>`, and a German court (VG Hannover) has ruled that Tag Manager itself
needs consent. The
[Google Tag Manager guide](https://okconsent.com/docs/google-tag-manager-cookie-consent/)
explains both ways. This is not legal advice.

## Before you start

- An OKConsent site with a published banner. Copy its site ID from the
  OKConsent dashboard.
- On the site's Banner page, under **More settings**, **Behavior**, **Use
  Google Consent Mode v2** is on. Without it, nothing passes the visitor's
  choice to Google's tags, and they keep the template's defaults.

## Install

1. Download `template.tpl` from
   [github.com/okconsent/gtm-template](https://github.com/okconsent/gtm-template)
   and import it: **Templates**, **Tag Templates**, **New**, the ⋮ menu,
   **Import**. The template was submitted to Google's Community Template
   Gallery on 13 December 2026 and is in review. Today you import the file;
   once it is listed, you can add "OKConsent Consent Banner and Consent Mode"
   from the gallery instead (**Templates**, **Tag Templates**, **Search
   Gallery**).
2. **Tags**, **New**, choose the template and enter your site ID.
3. Trigger: **Consent Initialization - All Pages**, and no other.
4. Remove any other cookie banner from the container and from the page. Do not
   also put OKConsent's script tag on the page.
5. Give every other tag that sets cookies consent checks: Google's tags have
   built-in checks; for other tags, add **additional consent checks**.
6. Click **Preview** and open your site. In Tag Assistant's **Consent** tab you
   see the defaults, and the visitor's choice as an update once they decide. Then publish the container.

## Fields

| Field | Required | What it does |
|---|---|---|
| Site ID | yes | Your site's ID from the OKConsent dashboard: letters, digits, `-` and `_` |
| Regional defaults | no | Rows of regions (ISO 3166-2, comma separated) with their own defaults, for example signals granted before a choice outside Europe. Empty by default, so every region starts with the tag's defaults. A signal named as granted and as denied is denied. Leave it empty for the EEA, the UK and Switzerland |
| Wait for update | no | How long Google's tags wait for the banner's consent update before they fire, in milliseconds. Default 500; `0` leaves it out |
| CDN address | no | Where the banner's script comes from. Keep the default, `https://cdn.okconsent.com` |

## What the tag does

On the Consent Initialization trigger the tag:

1. sets the default consent state: `ad_storage`, `analytics_storage`,
   `ad_user_data`, `ad_personalization` and `personalization_storage` denied;
   `functionality_storage` and `security_storage` granted; and the wait for
   update. Regional rows follow;
2. loads your site's banner script from the CDN, the same script as OKConsent's
   script tag;
3. once the script has loaded, passes a returning visitor's stored choice on
   to Google's tags (`updateConsentState`), with the values the banner gives
   for it; before a visitor has chosen it passes nothing;
4. reports success then, and failure when the site ID or the CDN address is
   invalid, the template may not load the script, or the script does not load.
   Unknown signal names, and regional rows without a region or a known signal,
   are left out. The defaults are set first, so Google's tags keep them if the
   script never arrives.

The banner sends each choice the visitor makes on the page to Google's tags.

## Permissions

| Permission | Value | Why |
|---|---|---|
| Injects scripts | `https://cdn.okconsent.com/s/*` | Only your site's banner script |
| Accesses global variables | `okconsent.consentMode`: execute only | Asking the banner for a returning visitor's stored choice |
| Accesses consent state | Write, the seven consent types; no read | Setting the defaults and passing on a stored choice |
| Logs to console | Debug and preview only | Reporting an invalid field |

The template calls only that one function of the banner and reads no other
globals, no cookies, no data layer and no page address.

## Limits

- The banner loads after the container, so it cannot hold back what starts
  before it: scripts in the page's `<head>` and tags that fire without consent
  checks. Google's tags run with the defaults until the visitor's choice
  reaches them, and what loads after the banner is held back as usual.
- Tag Manager itself loads before the visitor decides.
- A returning visitor's stored choice reaches the page's first Google tags when
  the banner's script arrives within the wait for update (500 ms by default).
  If it arrives later, those first tags run with the defaults, and the
  stored choice applies from the next tag on.
- Use one way to install OKConsent: this template, or OKConsent's script tag,
  not both, and no other cookie banner.
- Regional rows make Google's tags assume a signal is granted before a choice
  where you say so.

## Help

Questions and problems:
[open an issue](https://github.com/okconsent/gtm-template/issues).

## License

[Apache License 2.0](LICENSE)
