({
    getCertificateInitData : function(component) {

        let recordId = component.get("v.recordId");
        let action = component.get("c.getCertificateInitData");

        action.setParams({recordId});

        action.setCallback(this, response => { 
            let certificate = response.getReturnValue();
            console.log('certificate : ', certificate);
            let certificatePageUrl_vf = `https://unicefkr--devpro--c.sandbox.vf.force.com/apex/KOR_CertificateView_${certificate.KOR_Certificate_Type__c}?certificateId=${recordId}`;
            console.log('certificatePageUrl_vf : ' , certificatePageUrl_vf);
            component.set("v.isUrlRendered", true);
            component.set("v.certificatePageUrl_vf", certificatePageUrl_vf);
        });

        $A.enqueueAction(action);
    }
})