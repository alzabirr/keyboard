package com.example.keyboard.host;

import android.app.Activity;
import android.os.Bundle;
import android.text.InputType;
import android.webkit.WebView;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;

/** A plain app with one field of each kind. Java, because the test package has no Kotlin library of its own. */
public class HostActivity extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(40, 200, 40, 0);
        int text = InputType.TYPE_CLASS_TEXT;
        add(root, "message", text | InputType.TYPE_TEXT_FLAG_MULTI_LINE);
        add(root, "single", text);
        add(root, "password", text | InputType.TYPE_TEXT_VARIATION_PASSWORD);
        add(root, "phone", InputType.TYPE_CLASS_PHONE);
        Button send = new Button(this);
        send.setContentDescription("send");
        send.setOnClickListener(v -> ((EditText) root.getChildAt(0)).setText(""));
        root.addView(send);
        WebView web = new WebView(this);
        web.loadData("<textarea aria-label='web' style='width:90%;height:90px;font-size:20px'></textarea>", "text/html", "utf-8");
        root.addView(web, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 400));
        setContentView(root);
    }

    private void add(LinearLayout root, String name, int type) {
        EditText field = new EditText(this);
        field.setContentDescription(name);
        field.setInputType(type);
        root.addView(field);
    }
}
