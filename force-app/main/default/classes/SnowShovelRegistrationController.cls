/**
 * Handles submissions from the public snow shovel registration form,
 * including attaching an optional receipt upload to the new record.
 */
public with sharing class SnowShovelRegistrationController {

    @AuraEnabled
    public static Id submitRegistration(Snow_Shovel_Registration__c registration, String receiptFileName, String receiptBase64) {
        try {
            insert registration;

            if (String.isNotBlank(receiptBase64) && String.isNotBlank(receiptFileName)) {
                ContentVersion cv = new ContentVersion();
                cv.Title = receiptFileName;
                cv.PathOnClient = receiptFileName;
                cv.VersionData = EncodingUtil.base64Decode(receiptBase64);
                cv.FirstPublishLocationId = registration.Id;
                insert cv;
            }

            return registration.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
