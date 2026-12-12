___TERMS_OF_SERVICE___

By creating or modifying this file you agree to Google Tag Manager's Community
Template Gallery Developer Terms of Service available at
https://developers.google.com/tag-manager/gallery-tos (or such other URL as
Google may provide), as modified from time to time.


___INFO___

{
  "type": "TAG",
  "id": "cvt_temp_public_id",
  "version": 1,
  "securityGroups": [],
  "displayName": "OKConsent Consent Banner and Consent Mode",
  "categories": [
    "UTILITY",
    "TAG_MANAGEMENT"
  ],
  "brand": {
    "id": "brand_dummy",
    "displayName": ""
  },
  "description": "Loads your OKConsent consent banner and sets Google Consent Mode defaults to denied until the visitor decides. Fire it on the Consent Initialization - All Pages trigger.",
  "containerContexts": [
    "WEB"
  ]
}


___TEMPLATE_PARAMETERS___

[
  {
    "type": "TEXT",
    "name": "siteId",
    "displayName": "Site ID",
    "simpleValueType": true,
    "help": "The ID of your site in the OKConsent dashboard. The banner script is loaded from \u003cstrong\u003e\u0026lt;CDN address\u0026gt;/s/\u0026lt;site ID\u0026gt;.js\u003c/strong\u003e.",
    "valueValidators": [
      {
        "type": "NON_EMPTY"
      },
      {
        "type": "REGEX",
        "args": [
          "^[A-Za-z0-9_-]+$"
        ],
        "errorMessage": "Use the site ID as shown in the dashboard: letters, digits, hyphens and underscores only."
      }
    ]
  },
  {
    "type": "GROUP",
    "name": "regionalGroup",
    "displayName": "Regional defaults (optional)",
    "groupStyle": "ZIPPY_CLOSED",
    "subParams": [
      {
        "type": "PARAM_TABLE",
        "name": "regionDefaults",
        "displayName": "Defaults for specific regions",
        "help": "Without rows, every signal that needs consent is denied in all regions until the visitor decides. Add a row only if you want a different default for a region, for example visitors outside the EEA. A signal listed as both granted and denied is denied. Signals you leave out keep the default above.",
        "paramTableColumns": [
          {
            "param": {
              "type": "TEXT",
              "name": "region",
              "displayName": "Regions (comma separated, ISO 3166-2)",
              "simpleValueType": true,
              "valueValidators": [
                {
                  "type": "NON_EMPTY"
                }
              ]
            },
            "isUnique": true
          },
          {
            "param": {
              "type": "TEXT",
              "name": "granted",
              "displayName": "Granted signals (comma separated)",
              "simpleValueType": true
            },
            "isUnique": false
          },
          {
            "param": {
              "type": "TEXT",
              "name": "denied",
              "displayName": "Denied signals (comma separated)",
              "simpleValueType": true
            },
            "isUnique": false
          }
        ]
      }
    ]
  },
  {
    "type": "GROUP",
    "name": "advancedGroup",
    "displayName": "Advanced",
    "groupStyle": "ZIPPY_CLOSED",
    "subParams": [
      {
        "type": "TEXT",
        "name": "waitForUpdate",
        "displayName": "Wait for update (milliseconds)",
        "simpleValueType": true,
        "defaultValue": "500",
        "help": "How long Google tags wait for the banner to report a stored choice before they run with the defaults. 500 is the value the OKConsent runtime uses itself.",
        "valueValidators": [
          {
            "type": "NON_NEGATIVE_NUMBER"
          }
        ]
      },
      {
        "type": "TEXT",
        "name": "cdnBaseUrl",
        "displayName": "CDN address",
        "simpleValueType": true,
        "defaultValue": "https://cdn.okconsent.com",
        "help": "Where the banner script is loaded from. Leave the default. This template may only load scripts from the address in its permissions, so another address also needs a change to the template permissions.",
        "valueValidators": [
          {
            "type": "NON_EMPTY"
          },
          {
            "type": "REGEX",
            "args": [
              "^https://[^/?#\\s]+$"
            ],
            "errorMessage": "Use an https address without a path, for example https://cdn.example.com."
          }
        ]
      }
    ]
  }
]


___SANDBOXED_JS_FOR_WEB_TEMPLATE___

const callInWindow = require('callInWindow');
const encodeUriComponent = require('encodeUriComponent');
const getType = require('getType');
const injectScript = require('injectScript');
const logToConsole = require('logToConsole');
const makeInteger = require('makeInteger');
const queryPermission = require('queryPermission');
const setDefaultConsentState = require('setDefaultConsentState');
const updateConsentState = require('updateConsentState');

// The defaults of the OKConsent runtime (Google Consent Mode v2): every
// signal that needs consent is denied until the visitor decides.
const DENIED_BY_DEFAULT = [
  'ad_storage',
  'analytics_storage',
  'ad_user_data',
  'ad_personalization',
  'personalization_storage'
];
const GRANTED_BY_DEFAULT = ['functionality_storage', 'security_storage'];
const SIGNALS = DENIED_BY_DEFAULT.concat(GRANTED_BY_DEFAULT);

const splitList = (text) => {
  if (getType(text) !== 'string') return [];
  return text
    .split(',')
    .map((entry) => entry.trim())
    .filter((entry) => entry !== '');
};

let waitForUpdate = makeInteger(data.waitForUpdate);
if (!(waitForUpdate >= 0)) waitForUpdate = 500;

const withWait = (settings) => {
  if (waitForUpdate > 0) settings.wait_for_update = waitForUpdate;
  return settings;
};

// 1. Defaults, before anything else: Google tags see them even if the script
// below never loads. The updates come from the runtime (3. below).
const baseline = {};
DENIED_BY_DEFAULT.forEach((signal) => {
  baseline[signal] = 'denied';
});
GRANTED_BY_DEFAULT.forEach((signal) => {
  baseline[signal] = 'granted';
});
setDefaultConsentState(withWait(baseline));

const rows = getType(data.regionDefaults) === 'array' ? data.regionDefaults : [];
rows.forEach((row) => {
  const regions = splitList(row.region);
  const settings = {};
  let hasSignal = false;
  splitList(row.granted).forEach((signal) => {
    if (SIGNALS.indexOf(signal) !== -1) {
      settings[signal] = 'granted';
      hasSignal = true;
    }
  });
  // Listed last, so a signal named in both columns ends up denied.
  splitList(row.denied).forEach((signal) => {
    if (SIGNALS.indexOf(signal) !== -1) {
      settings[signal] = 'denied';
      hasSignal = true;
    }
  });
  if (regions.length === 0 || !hasSignal) return;
  settings.region = regions;
  setDefaultConsentState(withWait(settings));
});

// 2. The runtime for this site.
const siteId = data.siteId;
let baseUrl = getType(data.cdnBaseUrl) === 'string' ? data.cdnBaseUrl.trim() : '';
while (baseUrl.charAt(baseUrl.length - 1) === '/') {
  baseUrl = baseUrl.substring(0, baseUrl.length - 1);
}

if (
  getType(siteId) !== 'string' ||
  siteId === '' ||
  encodeUriComponent(siteId) !== siteId ||
  baseUrl.indexOf('https://') !== 0
) {
  logToConsole('OKConsent: the site ID or the CDN address is not valid.');
  data.gtmOnFailure();
  return;
}

// The query is the install source of this template (an entry of the list in
// packages/schema/src/install-source.ts); the CDN ignores it.
const url = baseUrl + '/s/' + siteId + '.js?src=gtm-template';
if (!queryPermission('inject_script', url)) {
  logToConsole('OKConsent: this template may not load ' + url + '.');
  data.gtmOnFailure();
  return;
}

// 3. A returning visitor's stored choice, before Tag Manager goes on. The
// runtime sends every decision through the data layer itself, but Tag Manager
// queues such commands behind the messages still waiting, so the choice
// stored on an earlier page would reach Google's tags only after this page's
// first tags fired. The runtime gives the signals of the stored choice
// (nothing before an answer), and the template passes them on at once.
const passStoredChoice = () => {
  const stored = callInWindow('okconsent.consentMode');
  if (getType(stored) === 'object') {
    const settings = {};
    let hasSignal = false;
    SIGNALS.forEach((signal) => {
      const state = stored[signal];
      if (state === 'granted' || state === 'denied') {
        settings[signal] = state;
        hasSignal = true;
      }
    });
    if (hasSignal) updateConsentState(settings);
  }
  data.gtmOnSuccess();
};
injectScript(url, passStoredChoice, data.gtmOnFailure, url);


___WEB_PERMISSIONS___

[
  {
    "instance": {
      "key": {
        "publicId": "logging",
        "versionId": "1"
      },
      "param": [
        {
          "key": "environments",
          "value": {
            "type": 1,
            "string": "debug"
          }
        }
      ]
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "inject_script",
        "versionId": "1"
      },
      "param": [
        {
          "key": "urls",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 1,
                "string": "https://cdn.okconsent.com/s/*"
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "access_globals",
        "versionId": "1"
      },
      "param": [
        {
          "key": "keys",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "key"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  },
                  {
                    "type": 1,
                    "string": "execute"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "okconsent.consentMode"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  },
  {
    "instance": {
      "key": {
        "publicId": "access_consent",
        "versionId": "1"
      },
      "param": [
        {
          "key": "consentTypes",
          "value": {
            "type": 2,
            "listItem": [
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "ad_storage"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "analytics_storage"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "ad_user_data"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "ad_personalization"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "functionality_storage"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "personalization_storage"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              },
              {
                "type": 3,
                "mapKey": [
                  {
                    "type": 1,
                    "string": "consentType"
                  },
                  {
                    "type": 1,
                    "string": "read"
                  },
                  {
                    "type": 1,
                    "string": "write"
                  }
                ],
                "mapValue": [
                  {
                    "type": 1,
                    "string": "security_storage"
                  },
                  {
                    "type": 8,
                    "boolean": false
                  },
                  {
                    "type": 8,
                    "boolean": true
                  }
                ]
              }
            ]
          }
        }
      ]
    },
    "clientAnnotations": {
      "isEditedByUser": true
    },
    "isRequired": true
  }
]


___TESTS___

scenarios:
- name: Sets the defaults and loads the runtime for the site
  code: |-
    const mockData = {
      siteId: 'site-123',
      cdnBaseUrl: 'https://cdn.okconsent.com/',
      waitForUpdate: '500',
      regionDefaults: []
    };
    let injected;
    mock('queryPermission', () => true);
    mock('injectScript', (url, onSuccess, onFailure, cacheToken) => {
      injected = url;
      onSuccess();
    });

    runCode(mockData);

    assertApi('setDefaultConsentState').wasCalledWith({
      ad_storage: 'denied',
      analytics_storage: 'denied',
      ad_user_data: 'denied',
      ad_personalization: 'denied',
      personalization_storage: 'denied',
      functionality_storage: 'granted',
      security_storage: 'granted',
      wait_for_update: 500
    });
    assertThat(injected).isEqualTo('https://cdn.okconsent.com/s/site-123.js?src=gtm-template');
    assertApi('gtmOnSuccess').wasCalled();
    assertApi('gtmOnFailure').wasNotCalled();
- name: Sets region specific defaults and ignores unknown signals
  code: |-
    const mockData = {
      siteId: 'site-123',
      cdnBaseUrl: 'https://cdn.okconsent.com',
      waitForUpdate: '0',
      regionDefaults: [
        {region: 'US, CA', granted: 'analytics_storage, nonsense', denied: 'ad_storage,analytics_storage'},
        {region: '', granted: 'ad_storage', denied: ''},
        {region: 'GB', granted: 'nonsense', denied: ''}
      ]
    };
    mock('queryPermission', () => true);
    mock('injectScript', (url, onSuccess) => {
      onSuccess();
    });

    runCode(mockData);

    assertApi('setDefaultConsentState').wasCalledWith({
      ad_storage: 'denied',
      analytics_storage: 'denied',
      region: ['US', 'CA']
    });
    assertApi('setDefaultConsentState').wasNotCalledWith({
      ad_storage: 'granted',
      wait_for_update: 0
    });
    assertApi('gtmOnSuccess').wasCalled();
- name: Fails closed when the runtime does not load
  code: |-
    mock('queryPermission', () => true);
    mock('injectScript', (url, onSuccess, onFailure) => {
      onFailure();
    });

    runCode({
      siteId: 'site-123',
      cdnBaseUrl: 'https://cdn.okconsent.com',
      waitForUpdate: '500'
    });

    assertApi('setDefaultConsentState').wasCalled();
    assertApi('gtmOnFailure').wasCalled();
    assertApi('gtmOnSuccess').wasNotCalled();
- name: Does not load anything for an invalid site ID
  code: |-
    mock('queryPermission', () => true);
    mock('injectScript', () => {
      fail('injectScript must not be called');
    });

    runCode({
      siteId: '../x/y',
      cdnBaseUrl: 'https://cdn.okconsent.com',
      waitForUpdate: '500'
    });

    assertApi('setDefaultConsentState').wasCalled();
    assertApi('gtmOnFailure').wasCalled();
- name: Does not load a script the permissions do not allow
  code: |-
    mock('queryPermission', () => false);
    mock('injectScript', () => {
      fail('injectScript must not be called');
    });

    runCode({
      siteId: 'site-123',
      cdnBaseUrl: 'https://other.example',
      waitForUpdate: '500'
    });

    assertApi('gtmOnFailure').wasCalled();
    assertApi('gtmOnSuccess').wasNotCalled();
- name: Passes a returning visitor's stored choice on before it finishes
  code: |-
    mock('queryPermission', () => true);
    mock('injectScript', (url, onSuccess) => {
      onSuccess();
    });
    mock('callInWindow', (path) => {
      assertThat(path).isEqualTo('okconsent.consentMode');
      return {
        ad_storage: 'denied',
        analytics_storage: 'granted',
        ad_user_data: 'denied',
        ad_personalization: 'denied',
        nonsense: 'granted',
        personalization_storage: 'maybe'
      };
    });

    runCode({
      siteId: 'site-123',
      cdnBaseUrl: 'https://cdn.okconsent.com',
      waitForUpdate: '500'
    });

    assertApi('updateConsentState').wasCalledWith({
      ad_storage: 'denied',
      analytics_storage: 'granted',
      ad_user_data: 'denied',
      ad_personalization: 'denied'
    });
    assertApi('gtmOnSuccess').wasCalled();
- name: Passes nothing before the visitor has answered
  code: |-
    mock('queryPermission', () => true);
    mock('injectScript', (url, onSuccess) => {
      onSuccess();
    });
    mock('callInWindow', () => null);

    runCode({
      siteId: 'site-123',
      cdnBaseUrl: 'https://cdn.okconsent.com',
      waitForUpdate: '500'
    });

    assertApi('updateConsentState').wasNotCalled();
    assertApi('gtmOnSuccess').wasCalled();


___NOTES___

OKConsent consent banner and Consent Mode template for Google Tag Manager.
Source, documentation and issues: see metadata.yaml.


