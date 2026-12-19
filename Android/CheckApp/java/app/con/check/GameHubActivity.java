package app.con.check;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/**
 * Provider directory for Con. This screen hands off to official services;
 * it does not claim to stream third-party games inside Con.
 */
public final class GameHubActivity extends Activity {
    private static final int BACKGROUND = Color.rgb(10, 13, 24);
    private static final int PANEL = Color.rgb(25, 30, 46);
    private static final int TEXT = Color.rgb(245, 247, 255);
    private static final int MUTED = Color.rgb(166, 175, 198);
    private int dp(float value) { return Math.round(value * getResources().getDisplayMetrics().density); }

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        getWindow().setStatusBarColor(BACKGROUND);
        getWindow().setNavigationBarColor(BACKGROUND);

        ScrollView scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        scroll.setBackgroundColor(BACKGROUND);
        LinearLayout page = new LinearLayout(this);
        page.setOrientation(LinearLayout.VERTICAL);
        page.setPadding(dp(22), dp(24), dp(22), dp(32));
        scroll.addView(page);

        TextView back = text("‹  Con'a dön", 15, MUTED, false);
        back.setPadding(0, 0, 0, dp(24));
        back.setOnClickListener(v -> finish());
        page.addView(back);

        page.addView(text("CON GAME HUB", 12, Color.rgb(119, 164, 255), true));
        TextView title = text("Oyun Merkezi", 30, TEXT, true);
        title.setPadding(0, dp(7), 0, dp(8));
        page.addView(title);
        page.addView(text("Oyun hesaplarını ve bulut oyun servislerini tek yerden keşfet. Oyunların oynanabilirliği ilgili sağlayıcının kataloğuna ve hesabına bağlıdır.", 14, MUTED, false));

        addCard(page, "NVIDIA GeForce NOW · GAME+", "Steam, Epic, Ubisoft ve Xbox hesaplarını desteklenen oyunlar için bağla. Yalnızca GAME+ kataloğundaki uygun oyunlar bulutta oynatılır.", "GAME+ sitesini aç", "https://gameplus.com.tr/");
        addCard(page, "Steam Link", "Steam oyunlarını telefonunda oynatmak için açık ve yapılandırılmış bir Steam bilgisayarı gerekir. Bilgisayar olmadan tek başına bulut hizmeti değildir.", "Steam Link sayfasını aç", "https://play.google.com/store/apps/details?id=com.valvesoftware.steamlink");
        addInfo(page, "Epic Games Store", "Epic hesabındaki oyunların bulunması, her oyunun bulutta oynatılabileceği anlamına gelmez. Epic oyunları için desteklenen bir bulut sağlayıcısı gerekir.");
        addInfo(page, "PlayStation · Con", "Mevcut PlayStation bağlantısı ayrı tutulur. PSN hesabındaki satın alımlar tek başına PS Plus bulut oynatma hakkı sağlamaz.");

        TextView note = text("Güvenlik: Bu ekranda Steam, Epic veya diğer sağlayıcıların parolalarını istemiyoruz. Hesap bağlantılarını yalnızca sağlayıcının resmî uygulamasında veya sitesinde yap.", 12, MUTED, false);
        note.setPadding(dp(2), dp(18), dp(2), 0);
        page.addView(note);
        setContentView(scroll);
    }

    private TextView text(String value, float size, int color, boolean bold) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setGravity(Gravity.CENTER_VERTICAL);
        if (bold) view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        return view;
    }

    private GradientDrawable panelBackground() {
        GradientDrawable shape = new GradientDrawable();
        shape.setColor(PANEL);
        shape.setCornerRadius(dp(18));
        shape.setStroke(dp(1), Color.rgb(48, 57, 80));
        return shape;
    }

    private void addCard(LinearLayout page, String heading, String description, String action, String url) {
        LinearLayout card = card(page, heading, description);
        TextView button = text(action + "  ↗", 14, Color.WHITE, true);
        button.setGravity(Gravity.CENTER);
        button.setPadding(dp(15), dp(12), dp(15), dp(12));
        GradientDrawable buttonBg = new GradientDrawable();
        buttonBg.setColor(Color.rgb(54, 105, 210));
        buttonBg.setCornerRadius(dp(12));
        button.setBackground(buttonBg);
        button.setOnClickListener(v -> open(url));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = dp(16);
        card.addView(button, params);
    }

    private void addInfo(LinearLayout page, String heading, String description) {
        card(page, heading, description);
    }

    private LinearLayout card(LinearLayout page, String heading, String description) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dp(17), dp(16), dp(17), dp(16));
        card.setBackground(panelBackground());
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = dp(16);
        page.addView(card, params);
        card.addView(text(heading, 17, TEXT, true));
        TextView body = text(description, 13, MUTED, false);
        body.setLineSpacing(dp(3), 1f);
        LinearLayout.LayoutParams bodyParams = new LinearLayout.LayoutParams(-1, -2);
        bodyParams.topMargin = dp(8);
        card.addView(body, bodyParams);
        return card;
    }

    private void open(String address) {
        Intent intent = new Intent(Intent.ACTION_VIEW, Uri.parse(address));
        try { startActivity(intent); }
        catch (Exception unavailable) {
            android.widget.Toast.makeText(this, "Bağlantı açılamadı. Tarayıcını kontrol et.", android.widget.Toast.LENGTH_LONG).show();
        }
    }
}
