using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class Login : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        // 2026-12-02：恢复直达商城（购买不再被带去充值页），充值入口放在商城页内
        string key = Request["key"];
        string sublocale = Request["sublocale"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "用户信息无效，请关闭页面重新打开.";
            Response.Redirect("err.aspx");
            return;
        }
        else if (Session["UserInfo"] != null)
        {
            if (!string.IsNullOrEmpty(key) && ((UserInfo)Session["UserInfo"]).key == key)
            {
                Response.Redirect("selectuser.aspx?key=" + key);
                return;
            }
        }
        // 2026-12-02：浏览器有 G22_ACC 免输账号密码直接进
        HttpCookie ckAuto = Request.Cookies["G22_ACC"];
        if (Session["UserInfo"] == null && ckAuto != null && !string.IsNullOrEmpty(ckAuto.Value))
        {
            UserInfo _uAuto = DataBase.GetUserInfoByUserid(ckAuto.Value);
            if (_uAuto != null)
            {
                _uAuto.key = key;
                Session["UserInfo"] = _uAuto;
                Response.Redirect("selectuser.aspx?key=" + key);
                return;
            }
        }        // 2026-12-03：设备记忆 —— Cookie 丢了也免登录（同一 IP+浏览器只登过一个账号时）
        if (Session["UserInfo"] == null)
        {
            string _devAcc = DataBase.GetDeviceAccount(DataBase.DeviceKey());
            if (!string.IsNullOrEmpty(_devAcc))
            {
                UserInfo _uDev = DataBase.GetUserInfoByUserid(_devAcc);
                if (_uDev != null)
                {
                    _uDev.key = key;
                    _uDev.selectcharname = DataBase.GetDeviceChar(DataBase.DeviceKey());
                    Session["UserInfo"] = _uDev;
                    Response.Redirect("selectuser.aspx?key=" + key);
                    return;
                }
            }
        }        if (Session["LoginMsg"] != null)
        {
            loginMsg.InnerText = Session["LoginMsg"].ToString();
            Session["LoginMsg"] = null;
        }
        tempkey.Value = key;
    }
}
