import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import submitRegistration from '@salesforce/apex/SnowShovelRegistrationController.submitRegistration';

const SHOVEL_SIZE_OPTIONS = [
    { label: '14 Inch', value: '14 Inch' },
    { label: '16 Inch', value: '16 Inch' },
    { label: '18 Inch', value: '18 Inch' },
    { label: '20 Inch', value: '20 Inch' },
    { label: 'Jumbo', value: 'Jumbo' }
];

const REQUIRED_FIELDS = [
    'First_Name__c',
    'Last_Name__c',
    'Email__c',
    'Phone__c',
    'Shovel_Size__c',
    'Purchase_Date__c',
    'Purchase_Location__c'
];

export default class SnowShovelRegistrationForm extends LightningElement {
    shovelSizeOptions = SHOVEL_SIZE_OPTIONS;
    registration = {};
    receiptFileName;
    receiptBase64;
    errorMessage;
    isSubmitting = false;
    submitted = false;

    handleFieldChange(event) {
        const field = event.target.dataset.field;
        this.registration = { ...this.registration, [field]: event.target.value };
    }

    handleFileSelected(event) {
        const file = event.target.files && event.target.files[0];
        if (!file) {
            this.receiptFileName = undefined;
            this.receiptBase64 = undefined;
            return;
        }

        this.receiptFileName = file.name;
        const reader = new FileReader();
        reader.onload = () => {
            this.receiptBase64 = reader.result.split(',')[1];
        };
        reader.readAsDataURL(file);
    }

    validate() {
        const missing = REQUIRED_FIELDS.filter((field) => !this.registration[field]);
        if (missing.length > 0) {
            this.errorMessage = 'Please fill in all required fields before submitting.';
            return false;
        }
        this.errorMessage = undefined;
        return true;
    }

    async handleSubmit() {
        if (!this.validate()) {
            return;
        }

        this.isSubmitting = true;
        try {
            await submitRegistration({
                registration: this.registration,
                receiptFileName: this.receiptFileName,
                receiptBase64: this.receiptBase64
            });

            this.submitted = true;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Your registration has been submitted.',
                    variant: 'success'
                })
            );
        } catch (error) {
            this.errorMessage =
                (error && error.body && error.body.message) || 'Something went wrong submitting your registration.';
        } finally {
            this.isSubmitting = false;
        }
    }
}
