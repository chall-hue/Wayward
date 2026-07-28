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
- **Registration form** (`force-app/main/default/flows/Snow_Shovel_Registration.flow-meta.xml`) —
  a declarative Screen Flow (no Apex): a first screen collects all the contact/purchase fields,
  a Create Records step inserts the `Snow_Shovel_Registration__c` record, and a second screen
  uses the native File Upload component to attach an optional receipt to that record. Being
  pure declarative Flow, it has no Apex code coverage requirement, so it deploys regardless of
  the org's overall Apex coverage.
- **Permission set** (`force-app/main/default/permissionsets/Snow_Shovel_Registration_Access.permissionset-meta.xml`) —
  grants the object/field access the flow needs to create records when run as a site guest
  user (Screen Flows on Experience Cloud pages run in the context of the running user, so this
  takes the place of any Apex-based access).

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

- **Expose the form publicly**: add the `Snow_Shovel_Registration` flow to an Experience Cloud
  (Digital Experience) page via the Flow component in Experience Builder, or embed it wherever
  customers should register their purchase.
- **Guest user access**: assign the `Snow_Shovel_Registration_Access` permission set to the
  site's guest user profile/permission set, confirm the guest profile has "Run Flows" enabled
  (on by default for most Experience Cloud site profiles), and grant the guest user "Create"
  access on Files (ContentVersion) so receipt uploads work for unauthenticated visitors.
- **Verify the flow in Flow Builder before deploying to production**: the File Upload screen
  component's metadata (`flowruntime:fileUpload` parameters) was hand-authored here rather than
  exported from an org, since this environment can't validate it against a live Salesforce
  metadata API. Deploy to a sandbox first, open the flow in Flow Builder, and confirm the
  upload step is configured as expected before promoting it.
- **Sending the welcome email**: this repo only adds the template. Wire up whatever should
  trigger it (e.g. a Flow or Process on Lead creation) inside your org, since that depends on
  your existing lead-source automation.