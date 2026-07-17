({
    setCertificateInitData : function(component) {

        let recordId = component.get("v.recordId");
        let action = component.get("c.setCertificateInitData");

        action.setParams({recordId});

        action.setCallback(this, response => { 
            let certificate = response.getReturnValue();
            console.log('certificate : ', certificate);
            let certificatePageUrl_vf = `https://unicefkr--devpro--c.sandbox.vf.force.com/apex/KOR_CertificateView_${certificate.KOR_Certificate_Type__c}?certificateId=${recordId}`;
            component.set("v.isUrlRendered", true);
            component.set("v.certificatePageUrl_vf", certificatePageUrl_vf);
            this.showToast('success', '인쇄 요청이 완료되었습니다.');
            $A.get('e.force:refreshView').fire();
        });

        $A.enqueueAction(action);
    },
    
    showToast : function(type, message) {
        var evt = $A.get("e.force:showToast");
        evt.setParams({
                type : type,
                message : message
        });
        evt.fire();
    }


})