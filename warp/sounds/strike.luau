length(0.16)
return (lowpass(noise(), 2400) * decay(0.038, 3) + expr("sin(tau*155*t)") * decay(0.15, 5)) * 0.42
