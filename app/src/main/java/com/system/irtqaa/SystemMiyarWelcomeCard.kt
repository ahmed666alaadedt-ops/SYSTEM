package com.system.irtqaa

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun SystemMiyarWelcomeCard(
    onExplainClick: () -> Unit,
    onTalkClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    // Miyar and Adam are both permanent guides; neither is replaced based on player gender.
    val world = SystemWorldThemeRuntime.currentWorld
        ?: SystemWorldKind.MODERN_REALISTIC

    val accent = when (world) {
        SystemWorldKind.MODERN_REALISTIC -> Color(0xFF35D9F2)
        SystemWorldKind.MYTHOLOGY_HISTORY -> Color(0xFFE6B65C)
        SystemWorldKind.FANTASY -> Color(0xFFB69BFF)
        SystemWorldKind.GREED_ISLAND -> Color(0xFF65E6A6)
    }
    val background = when (world) {
        SystemWorldKind.MODERN_REALISTIC -> listOf(Color(0xFF101827), Color(0xFF172B42), Color(0xFF211B36))
        SystemWorldKind.MYTHOLOGY_HISTORY -> listOf(Color(0xFF28170F), Color(0xFF49301B), Color(0xFF21150F))
        SystemWorldKind.FANTASY -> listOf(Color(0xFF100D25), Color(0xFF29234B), Color(0xFF17132F))
        SystemWorldKind.GREED_ISLAND -> listOf(Color(0xFF062019), Color(0xFF123C35), Color(0xFF08251F))
    }

    Card(
        modifier = modifier.fillMaxWidth().heightIn(min = 250.dp, max = 280.dp),
        shape = RoundedCornerShape(24.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xE6101828)),
        elevation = CardDefaults.cardElevation(defaultElevation = 10.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxSize()
                .background(Brush.linearGradient(background))
                .padding(horizontal = 12.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            // Replace the old static launcher-logo portrait with the live Godot 3D stage.
            Box(
                modifier = Modifier
                    .width(142.dp)
                    .height(220.dp)
            ) {
                SystemCompanion3DPreview(modifier = Modifier.fillMaxSize())
            }

            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.Center
            ) {
                Text(
                    text = "مرشدا SYSTEM WORLD",
                    color = accent,
                    fontSize = 17.sp,
                    fontWeight = FontWeight.Black
                )
                Spacer(Modifier.height(5.dp))
                Text(
                    text = "ميار  •  قائدة نقابة الصيادين",
                    color = Color.White,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = "التسجيل والاختبارات والمهام ومكافآت الصيادين.",
                    color = Color(0xFFD7E2F0),
                    fontSize = 10.sp
                )
                Spacer(Modifier.height(4.dp))
                Text(
                    text = "آدم  •  قائد برج القوة",
                    color = Color.White,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold
                )
                Text(
                    text = "الطوابق والتحديات والرتب والجوائز.",
                    color = Color(0xFFD7E2F0),
                    fontSize = 10.sp
                )
                Spacer(Modifier.height(8.dp))
                Button(
                    onClick = onExplainClick,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = accent,
                        contentColor = Color.Black
                    )
                ) {
                    Text("تحدث مع ميار", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
                Button(
                    onClick = onTalkClick,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFF18364A),
                        contentColor = accent
                    )
                ) {
                    Text("تحدث مع آدم", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}
