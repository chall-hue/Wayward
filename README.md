# Wayward

Salesforce metadata (Salesforce DX format) for the snow shovel lead/registration workflow.

## What's in here

- **Lead welcome email** (`force-app/main/default/email/Lead_Welcome/`) — classic HTML email
  template with merge tokens for the lead's first name (`{!Lead.FirstName}`), lead source
  (`{!Lead.LeadSource}`), and product of interest (`{!Lead.Product_Interested_In__c}`, a new
  custom field added to Lead in `objects/Lead/fields/`).
- **Snow Shovel Registration** (`force-app/main/default/objects/Snow_Shovel_Registration__c/`) —
  custom object that captures registrant contact info (first/last name, email, phone, optional
  company), shovel size purchased (14", 16", 18", 20", Jumbo), purchase date, and purchase
  location.
- **Registration form** (`force-app/main/default/lwc/snowShovelRegistrationForm/`) — Lightning
  web component that renders the form above plus a receipt upload, backed by
  `SnowShovelRegistrationController.cls`, which inserts the registration record and attaches the
  uploaded receipt as a Salesforce File (`ContentVersion`/`ContentDocumentLink`). Includes an
  Apex test class.
- **Permission set** (`force-app/main/default/permissionsets/Snow_Shovel_Registration_Access.permissionset-meta.xml`) —
  grants the object/field/Apex access needed for the form to work when embedded on a public
  page (e.g. assigned to an Experience Cloud site's guest user).

## Deploying

This is nothing more than metadata sitting in git — it has not been deployed to any Salesforce
org. To deploy it with Salesforce CLI (`sf`):

```
sf project deploy start --manifest manifest/package.xml --target-org <your-org-alias>
```

or deploy the whole `force-app` directory:

```
sf project deploy start --source-dir force-app --target-org <your-org-alias>
```

## Manual steps after deploying (not automatable from here)

- **Expose the form publicly**: drop the `snowShovelRegistrationForm` component onto an
  Experience Cloud (Digital Experience) page, or embed it wherever customers should register
  their purchase.
- **Guest user access**: assign the `Snow_Shovel_Registration_Access` permission set to the
  site's guest user profile/permission set, and grant the guest user "Create" access on Files
  (ContentVersion) so receipt uploads work for unauthenticated visitors.
- **Sending the welcome email**: this repo only adds the template. Wire up whatever should
  trigger it (e.g. a Flow or Process on Lead creation) inside your org, since that depends on
  your existing lead-source automation.