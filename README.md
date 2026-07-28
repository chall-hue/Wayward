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
- **RMA Request** (`force-app/main/default/objects/RMA_Request__c/`) — custom object for
  post-purchase return and warranty-claim requests: request type (Return / Warranty Claim),
  contact info, shovel size, purchase date/location, usage type (residential/commercial, for
  warranty term purposes), a return reason or defect description, and an internal status field.
- **RMA / Warranty Request form** (`force-app/main/default/flows/RMA_Warranty_Request.flow-meta.xml`) —
  another declarative Screen Flow (no Apex). Screen 1 asks whether the customer wants to return
  an item or file a warranty claim and collects shared contact/purchase info; a Decision element
  branches to a Return-specific or Warranty-specific screen; both converge on a Create Records
  step that inserts the `RMA_Request__c` record; a final screen offers a receipt/photo upload
  against that record.
- **RMA permission set** (`force-app/main/default/permissionsets/RMA_Request_Access.permissionset-meta.xml`) —
  same purpose as the registration permission set, scoped to `RMA_Request__c`.
- **Warranty policy content** (`docs/policies/warranty-policy.md`) — portable warranty page
  copy (not Salesforce metadata) written from the return/warranty interview answers, for use on
  the website or pasted into an Experience Cloud CMS page. Two items in it are marked as
  assumptions pending your confirmation (see below).

### Case system (for agents)

Standard Salesforce Case management, extended rather than reconfigured, so nothing here can
overwrite config your org may already have:

- **Case fields** (`force-app/main/default/objects/Case/fields/`) — `Issue_Area__c`, a new
  picklist (Product Defect, Return Request, Registration Page Issue, RMA/Warranty Page Issue,
  General Inquiry) used for routing and reporting. It's deliberately a new field rather than a
  reuse of the standard `Type`/`Origin` picklists, since those are org-wide `StandardValueSet`
  metadata and redeploying one blindly can wipe out values your org already uses. Also adds
  `Related_RMA_Request__c` and `Related_Registration__c` lookups so agents can jump straight to
  the source record from a case.
- **Record Types** (`force-app/main/default/objects/Case/recordTypes/`) — `Product_Issue` and
  `Website_Form_Issue`, available for agents to select/reclassify with. The intake flows below
  don't set these automatically (see manual steps — doing so requires the flow's running user's
  profile to have the record type assigned, which isn't guaranteed without a sandbox to verify).
- **Queues** (`force-app/main/default/queues/`) — `Product_Support_Queue` and
  `Web_Support_Queue`.
- **Assignment Rule** (`force-app/main/default/assignmentRules/Case.assignmentRules-meta.xml`) —
  routes by `Issue_Area__c` to the matching queue. Both intake flows below set `OwnerId`
  directly (more reliable from a Flow than invoking assignment rules), so this rule mainly
  exists for any future channel (Web-to-Case, Email-to-Case, manual "reassign") that relies on
  it.
- **Report a Problem form** (`force-app/main/default/flows/Report_a_Problem.flow-meta.xml`) —
  new public Screen Flow, no Apex: customer picks what's wrong (shovel problem, registration
  page issue, RMA/warranty page issue, or something else), gives contact info and a
  description, and can attach a screenshot. The flow looks up the right queue by
  `DeveloperName` and creates a `Case` owned by it.
- **RMA/Warranty flow now creates a Case too** — `RMA_Warranty_Request.flow-meta.xml` was
  updated so that after the `RMA_Request__c` record is created, it also creates a linked `Case`
  (Subject/Description/Issue Area computed from which branch the customer took), owned by
  `Product_Support_Queue`, via `Related_RMA_Request__c`. Every return or warranty submission is
  now something an agent can actually see and work.
- **Permission sets** — `Case_Intake_Guest_Access` (Case create + field edit, for the guest
  users running the two flows above) and `Case_Support_Agent` (assign to your support agents:
  visibility into the new Case fields plus read access to `Snow_Shovel_Registration__c` and
  edit access to `RMA_Request__c` for cross-reference/status updates).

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
- **Expose the RMA form publicly**: same as above — add the `RMA_Warranty_Request` flow to an
  Experience Cloud page, and assign `RMA_Request_Access` (plus Files "Create" access) to the
  guest user.
- **Confirm two open assumptions in `docs/policies/warranty-policy.md`**: the commercial-use
  warranty term is currently assumed at 1 year (not yet decided), and the proof-of-purchase
  requirement for warranty claims is assumed to be required (not yet decided). Both are called
  out inline in that file — update the flow's warranty text and the object's picklists/logic if
  you land on different answers.
- **Return policy as a standalone page**: only the warranty page was requested this round. If
  you also want the return policy (90-day window, any-condition returns, full refund, free
  return shipping) written up as its own customer-facing page rather than just the in-flow
  copy on the Return branch, let me know and I'll add it.
- **Expose the Report a Problem form publicly**: same pattern as the other two — add the
  `Report_a_Problem` flow to an Experience Cloud page, and assign `Case_Intake_Guest_Access`
  (plus Files "Create" access) to the guest user.
- **Assign agents to the queues**: queue *membership* (which users/roles/groups belong to
  `Product_Support_Queue` and `Web_Support_Queue`) isn't something this metadata sets — add your
  agents to each queue in Setup → Queues.
- **Assign `Case_Support_Agent` to your support agents** so they can see `Issue_Area__c`,
  `Related_RMA_Request__c`, `Related_Registration__c`, and the RMA/registration fields
  referenced from a case.
- **Verify guest access to the Group (queue) lookup in a sandbox first**: both intake flows
  query the standard `Group` object to find a queue's Id by `DeveloperName`. This is a common,
  well-supported Flow pattern, but guest-user visibility into standard objects can have
  org-specific quirks — confirm the queue lookup actually resolves (rather than silently
  leaving the case unowned) before promoting to production.
- **If you want Record Types auto-assigned by the flows**: right now `Product_Issue` and
  `Website_Form_Issue` exist for agents to use manually, but the intake flows don't set them.
  Wiring that up is a small addition (a Get Records lookup on `RecordType` by `DeveloperName`,
  same pattern as the queue lookups) — just make sure the record type is assigned to whichever
  profile the flow runs as first, or record creation will fail.