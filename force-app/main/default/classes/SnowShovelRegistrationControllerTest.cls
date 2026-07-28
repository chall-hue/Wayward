@isTest
private class SnowShovelRegistrationControllerTest {

    private static Snow_Shovel_Registration__c buildRegistration() {
        return new Snow_Shovel_Registration__c(
            First_Name__c = 'Jamie',
            Last_Name__c = 'Rivera',
            Email__c = 'jamie.rivera@example.com',
            Phone__c = '555-123-4567',
            Shovel_Size__c = '18 Inch',
            Purchase_Date__c = Date.today().addDays(-3),
            Purchase_Location__c = 'Main Street Hardware'
        );
    }

    @isTest
    static void testSubmitRegistrationWithoutReceipt() {
        Snow_Shovel_Registration__c registration = buildRegistration();

        Test.startTest();
        Id newId = SnowShovelRegistrationController.submitRegistration(registration, null, null);
        Test.stopTest();

        System.assertNotEquals(null, newId, 'Expected the registration to be inserted and return an Id.');

        Snow_Shovel_Registration__c saved = [
            SELECT First_Name__c, Last_Name__c, Email__c, Shovel_Size__c
            FROM Snow_Shovel_Registration__c
            WHERE Id = :newId
        ];
        System.assertEquals('Jamie', saved.First_Name__c);
        System.assertEquals('18 Inch', saved.Shovel_Size__c);

        List<ContentDocumentLink> links = [
            SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :newId
        ];
        System.assertEquals(0, links.size(), 'No receipt was uploaded, so no file should be attached.');
    }

    @isTest
    static void testSubmitRegistrationWithReceipt() {
        Snow_Shovel_Registration__c registration = buildRegistration();
        String base64Receipt = EncodingUtil.base64Encode(Blob.valueOf('fake receipt contents'));

        Test.startTest();
        Id newId = SnowShovelRegistrationController.submitRegistration(registration, 'receipt.pdf', base64Receipt);
        Test.stopTest();

        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocument.Title FROM ContentDocumentLink WHERE LinkedEntityId = :newId
        ];
        System.assertEquals(1, links.size(), 'Expected the receipt to be attached to the registration record.');
        System.assertEquals('receipt.pdf', links[0].ContentDocument.Title);
    }

    @isTest
    static void testSubmitRegistrationMissingRequiredFieldThrows() {
        Snow_Shovel_Registration__c incomplete = new Snow_Shovel_Registration__c(
            First_Name__c = 'Jamie'
        );

        Boolean threw = false;
        Test.startTest();
        try {
            SnowShovelRegistrationController.submitRegistration(incomplete, null, null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Expected missing required fields to raise an AuraHandledException.');
    }
}
